package com.menuscanner.review;

import com.google.gson.Gson;
import com.google.gson.JsonObject;
import com.google.gson.JsonParser;
import com.menuscanner.review.dao.ReviewPushDAO;

import java.io.InputStream;
import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.security.KeyFactory;
import java.security.PrivateKey;
import java.security.Signature;
import java.security.spec.PKCS8EncodedKeySpec;
import java.time.Duration;
import java.util.Base64;
import java.util.List;
import java.util.Map;
import java.util.Properties;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

/**
 * Push notifications to the owners' Android app via Firebase Cloud Messaging (HTTP v1, free).
 * Needs the Firebase service-account JSON at {@code review.fcm.serviceAccount} (outside the WAR,
 * default /opt/menuscanner-data/fcm-service-account.json); without it every call is a no-op.
 * Sending runs on a background thread, so a customer's request never waits for Google.
 */
public final class PushSender {

    private static final String SCOPE = "https://www.googleapis.com/auth/firebase.messaging";
    private static final ExecutorService POOL = Executors.newSingleThreadExecutor(r -> {
        Thread t = new Thread(r, "fcm-push");
        t.setDaemon(true);
        return t;
    });
    private static final HttpClient HTTP = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(10)).build();
    private static final Gson GSON = new Gson();
    private static final ReviewPushDAO DAO = new ReviewPushDAO();
    private static final String ACCOUNT_FILE;

    private static JsonObject account;          // the service-account JSON, loaded once
    private static String accessToken;
    private static long accessTokenUntil;       // epoch millis

    static {
        String f = "/opt/menuscanner-data/fcm-service-account.json";
        try (InputStream is = PushSender.class.getClassLoader().getResourceAsStream("application.properties")) {
            Properties p = new Properties();
            if (is != null) p.load(is);
            f = p.getProperty("review.fcm.serviceAccount", f).trim();
        } catch (Exception ignored) {
            // default path
        }
        ACCOUNT_FILE = f;
    }

    private PushSender() {}

    /** Sends to every phone logged in as the owner of this sticker. {@code tab} opens that dashboard tab. */
    public static void toStickerOwner(long scannerId, String title, String body, String tab) {
        toStickerOwner(scannerId, "alert", title, body, tab, Map.of());
    }

    /**
     * {@code type} = vip | stamp | scratch | summary; {@code extra} goes into the data (e.g. "wa" =
     * a wa.me link for the notification's WhatsApp button).
     */
    public static void toStickerOwner(long scannerId, String type, String title, String body, String tab,
                                      Map<String, String> extra) {
        POOL.submit(() -> {
            try {
                List<String> tokens = DAO.tokensForScanner(scannerId);
                if (tokens.isEmpty() || !ready()) return;
                String url = "/review/dashboard?scanner=" + scannerId + (tab == null ? "" : "&tab=" + URLEncoder.encode(tab, StandardCharsets.UTF_8));
                Map<String, String> data = new java.util.LinkedHashMap<>(extra);
                data.put("type", type);
                data.put("title", title);
                data.put("body", body);
                data.put("url", url);
                data.put("scanner", String.valueOf(scannerId));
                for (String t : tokens) send(t, data);
            } catch (Exception e) {
                System.err.println("[PushSender] " + e.getMessage());
            }
        });
    }

    private static synchronized boolean ready() {
        if (account != null) return true;
        try {
            Path p = Path.of(ACCOUNT_FILE);
            if (!Files.isReadable(p)) return false;
            account = JsonParser.parseString(Files.readString(p)).getAsJsonObject();
            return true;
        } catch (Exception e) {
            System.err.println("[PushSender] cannot read service account: " + e.getMessage());
            return false;
        }
    }

    /** Data-only, high priority: the app shows it itself (WhatsApp button, grouping), even when closed. */
    private static void send(String token, Map<String, String> data) throws Exception {
        Map<String, Object> msg = Map.of("message", Map.of(
                "token", token,
                "android", Map.of("priority", "high", "ttl", "86400s"),
                "data", data));
        HttpRequest req = HttpRequest.newBuilder(URI.create("https://fcm.googleapis.com/v1/projects/"
                        + account.get("project_id").getAsString() + "/messages:send"))
                .timeout(Duration.ofSeconds(15))
                .header("Authorization", "Bearer " + accessToken())
                .header("Content-Type", "application/json; charset=UTF-8")
                .POST(HttpRequest.BodyPublishers.ofString(GSON.toJson(msg)))
                .build();
        HttpResponse<String> res = HTTP.send(req, HttpResponse.BodyHandlers.ofString());
        if (res.statusCode() == 404 || (res.statusCode() == 400 && res.body().contains("INVALID_ARGUMENT") && res.body().contains("token"))
                || res.body().contains("UNREGISTERED")) {
            DAO.deleteToken(token);                       // app uninstalled or token replaced
        } else if (res.statusCode() >= 300) {
            System.err.println("[PushSender] FCM " + res.statusCode() + ": " + res.body());
        }
    }

    /** OAuth access token from the service account (signed JWT), cached for ~50 minutes. */
    private static synchronized String accessToken() throws Exception {
        long now = System.currentTimeMillis();
        if (accessToken != null && now < accessTokenUntil) return accessToken;
        String tokenUri = account.has("token_uri") ? account.get("token_uri").getAsString() : "https://oauth2.googleapis.com/token";
        long iat = now / 1000;
        String header = b64("{\"alg\":\"RS256\",\"typ\":\"JWT\"}");
        String claims = b64(GSON.toJson(Map.of("iss", account.get("client_email").getAsString(), "scope", SCOPE,
                "aud", tokenUri, "iat", iat, "exp", iat + 3600)));
        Signature sig = Signature.getInstance("SHA256withRSA");
        sig.initSign(privateKey(account.get("private_key").getAsString()));
        sig.update((header + "." + claims).getBytes(StandardCharsets.UTF_8));
        String jwt = header + "." + claims + "." + Base64.getUrlEncoder().withoutPadding().encodeToString(sig.sign());

        HttpRequest req = HttpRequest.newBuilder(URI.create(tokenUri))
                .timeout(Duration.ofSeconds(15))
                .header("Content-Type", "application/x-www-form-urlencoded")
                .POST(HttpRequest.BodyPublishers.ofString("grant_type=" + URLEncoder.encode("urn:ietf:params:oauth:grant-type:jwt-bearer", StandardCharsets.UTF_8)
                        + "&assertion=" + jwt))
                .build();
        HttpResponse<String> res = HTTP.send(req, HttpResponse.BodyHandlers.ofString());
        if (res.statusCode() != 200) throw new IllegalStateException("token " + res.statusCode());
        JsonObject o = JsonParser.parseString(res.body()).getAsJsonObject();
        accessToken = o.get("access_token").getAsString();
        accessTokenUntil = now + Math.max(60, o.get("expires_in").getAsLong() - 600) * 1000;
        return accessToken;
    }

    private static PrivateKey privateKey(String pem) throws Exception {
        String b = pem.replace("-----BEGIN PRIVATE KEY-----", "").replace("-----END PRIVATE KEY-----", "").replaceAll("\\s", "");
        return KeyFactory.getInstance("RSA").generatePrivate(new PKCS8EncodedKeySpec(Base64.getDecoder().decode(b)));
    }

    private static String b64(String s) {
        return Base64.getUrlEncoder().withoutPadding().encodeToString(s.getBytes(StandardCharsets.UTF_8));
    }
}
