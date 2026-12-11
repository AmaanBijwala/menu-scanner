package com.menuscanner.util;

import com.menuscanner.review.ReviewConfig;
import jakarta.servlet.http.Cookie;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.time.LocalDate;
import java.util.HexFormat;
import java.util.Properties;

/**
 * "Stay logged in" for The Socio Advert Android app only. The app adds {@link #APP_UA} to its
 * User-Agent; on a successful login from the app we set a signed cookie that restores the login
 * for {@link #DAYS} days after the server session ends. The website's logins are unchanged.
 * <p>
 * Cookie value: {@code id.expiryEpochDay.fingerprint.signature}. The fingerprint is taken from the
 * current password (hash), so changing the password ends every remembered login.
 */
public final class AppLogin {

    public static final String APP_UA       = "TheSocioAdvertApp";
    public static final String OWNER_COOKIE = "tsa_ow";
    public static final String ADMIN_COOKIE = "tsa_ad";
    private static final int DAYS = 90;

    private static final String ADMIN_PASSWORD;
    static {
        String pw = "";
        try (InputStream is = AppLogin.class.getClassLoader().getResourceAsStream("application.properties")) {
            Properties p = new Properties();
            if (is != null) p.load(is);
            pw = p.getProperty("admin.password", "");
        } catch (Exception ignored) {
            // no admin remember-me without config
        }
        ADMIN_PASSWORD = pw;
    }

    private AppLogin() {}

    public static boolean isApp(HttpServletRequest req) {
        String ua = req.getHeader("User-Agent");
        return ua != null && ua.contains(APP_UA);
    }

    // ── owners (Product 2 dashboard) ─────────────────────────────────────────

    public static void rememberOwner(HttpServletRequest req, HttpServletResponse resp, long ownerId, String passwordHash) {
        if (isApp(req)) set(req, resp, OWNER_COOKIE, "owner", String.valueOf(ownerId), passwordHash);
    }

    /** Owner id from a valid cookie, or null. {@code currentHash} looks up the owner's password hash now. */
    public static Long ownerFromCookie(HttpServletRequest req, java.util.function.LongFunction<String> currentHash) {
        String[] p = read(req, OWNER_COOKIE);
        if (p == null || !p[0].matches("\\d{1,18}")) return null;
        long id = Long.parseLong(p[0]);
        String hash = currentHash.apply(id);
        return hash != null && valid("owner", p, hash) ? id : null;
    }

    // ── super admin ──────────────────────────────────────────────────────────

    public static void rememberAdmin(HttpServletRequest req, HttpServletResponse resp) {
        if (isApp(req) && !ADMIN_PASSWORD.isEmpty()) set(req, resp, ADMIN_COOKIE, "admin", "1", ADMIN_PASSWORD);
    }

    public static boolean adminFromCookie(HttpServletRequest req) {
        String[] p = read(req, ADMIN_COOKIE);
        return p != null && !ADMIN_PASSWORD.isEmpty() && valid("admin", p, ADMIN_PASSWORD);
    }

    public static void forget(HttpServletRequest req, HttpServletResponse resp, String name) {
        Cookie c = new Cookie(name, "");
        c.setPath(path(req));
        c.setMaxAge(0);
        resp.addCookie(c);
    }

    // ── internals ────────────────────────────────────────────────────────────

    private static void set(HttpServletRequest req, HttpServletResponse resp, String name, String kind, String id, String secretMaterial) {
        if (ReviewConfig.rewardsSecret().isEmpty()) return;
        long until = LocalDate.now().plusDays(DAYS).toEpochDay();
        String fp = fingerprint(secretMaterial);
        Cookie c = new Cookie(name, id + "." + until + "." + fp + "." + sign(kind + "|" + id + "|" + until + "|" + fp));
        c.setPath(path(req));
        c.setMaxAge(DAYS * 24 * 3600);
        c.setHttpOnly(true);
        c.setSecure(req.isSecure() || "https".equalsIgnoreCase(req.getHeader("X-Forwarded-Proto")));
        c.setAttribute("SameSite", "Lax");
        resp.addCookie(c);
    }

    private static String[] read(HttpServletRequest req, String name) {
        if (req.getCookies() == null || ReviewConfig.rewardsSecret().isEmpty()) return null;
        for (Cookie c : req.getCookies()) {
            if (!name.equals(c.getName())) continue;
            String[] p = c.getValue().split("\\.");
            return p.length == 4 && p[1].matches("\\d{1,7}") ? p : null;
        }
        return null;
    }

    private static boolean valid(String kind, String[] p, String secretMaterial) {
        if (Long.parseLong(p[1]) < LocalDate.now().toEpochDay()) return false;                 // expired
        if (!MessageDigest.isEqual(fingerprint(secretMaterial).getBytes(StandardCharsets.UTF_8),
                                   p[2].getBytes(StandardCharsets.UTF_8))) return false;     // password changed
        String expected = sign(kind + "|" + p[0] + "|" + p[1] + "|" + p[2]);
        return MessageDigest.isEqual(expected.getBytes(StandardCharsets.UTF_8), p[3].getBytes(StandardCharsets.UTF_8));
    }

    private static String fingerprint(String s) {
        try {
            byte[] d = MessageDigest.getInstance("SHA-256").digest(("fp|" + s).getBytes(StandardCharsets.UTF_8));
            return HexFormat.of().formatHex(d).substring(0, 16);
        } catch (Exception e) {
            throw new IllegalStateException(e);
        }
    }

    private static String sign(String data) {
        try {
            Mac mac = Mac.getInstance("HmacSHA256");
            mac.init(new SecretKeySpec(("applogin|" + ReviewConfig.rewardsSecret()).getBytes(StandardCharsets.UTF_8), "HmacSHA256"));
            return HexFormat.of().formatHex(mac.doFinal(data.getBytes(StandardCharsets.UTF_8))).substring(0, 32);
        } catch (Exception e) {
            throw new IllegalStateException(e);
        }
    }

    private static String path(HttpServletRequest req) {
        String p = req.getContextPath();
        return p == null || p.isEmpty() ? "/" : p;
    }
}
