package com.menuscanner.review.model;

import java.net.URI;
import java.util.Locale;
import java.util.Set;

/**
 * The apps a review sticker can send customers to. The declaration order is the order
 * they appear everywhere (choice page, dashboard, reports), with Google first.
 */
public enum ReviewPlatform {

    GOOGLE   ("Google",    "Rate us on Google",     Set.of("g.page", "goo.gl", "maps.app.goo.gl", "google.com", "google.co.in")),
    INSTAGRAM("Instagram", "Follow us on Instagram", Set.of("instagram.com", "instagr.am")),
    FACEBOOK ("Facebook",  "Like us on Facebook",    Set.of("facebook.com", "fb.com", "fb.me")),
    WHATSAPP ("WhatsApp Channel", "Join our WhatsApp Channel", Set.of("whatsapp.com", "wa.me")),
    YOUTUBE  ("YouTube",   "Subscribe on YouTube",   Set.of("youtube.com", "youtu.be")),
    SWIGGY   ("Swiggy",    "Order on Swiggy",        Set.of("swiggy.com", "swiggy.in", "swig.gy")),
    ZOMATO   ("Zomato",    "Order on Zomato",        Set.of("zomato.com", "zoma.to")),
    /** Rapido's Ownly has no fixed web domain we can check, so any https link is accepted. */
    OWNLY    ("Ownly",     "Order on Ownly",         Set.of()),
    /** The shop's own WhatsApp number as a wa.me chat link (owners type just the number). */
    CHAT     ("WhatsApp chat", "Chat on WhatsApp",   Set.of("wa.me", "api.whatsapp.com"));

    private final String label;
    private final String callToAction;
    private final Set<String> hosts;

    ReviewPlatform(String label, String callToAction, Set<String> hosts) {
        this.label        = label;
        this.callToAction = callToAction;
        this.hosts        = hosts;
    }

    public String getLabel()        { return label; }
    public String getCallToAction() { return callToAction; }
    /** Lower-case name, used in URLs (/s/{code}/go/instagram) and form field names. */
    public String getKey()          { return name().toLowerCase(Locale.ROOT); }
    public String getName()         { return name(); }

    /** Example shown in empty link boxes. */
    public String getPlaceholder() {
        return switch (this) {
            case GOOGLE    -> "https://g.page/r/.../review";
            case INSTAGRAM -> "@yourpage or instagram.com/yourpage";
            case FACEBOOK  -> "facebook.com/yourpage";
            case WHATSAPP  -> "https://whatsapp.com/channel/...";
            case YOUTUBE   -> "youtube.com/@yourchannel";
            case SWIGGY    -> "https://www.swiggy.com/city/mumbai/your-restaurant-...";
            case ZOMATO    -> "https://www.zomato.com/mumbai/your-restaurant/order";
            case OWNLY     -> "Your Ownly / Rapido share link";
            case CHAT      -> "WhatsApp number, e.g. 98765 43210";
        };
    }

    /** Case-insensitive lookup by {@link #getKey()}; null when unknown. */
    public static ReviewPlatform fromKey(String key) {
        if (key == null) return null;
        for (ReviewPlatform p : values()) {
            if (p.getKey().equalsIgnoreCase(key.trim())) return p;
        }
        return null;
    }

    /**
     * Cleans up what an owner pastes: adds a missing https://, and for Instagram turns
     * "@handle" or a bare handle into a profile URL.
     *
     * @return null for blank input (= link removed)
     * @throws IllegalArgumentException when the link doesn't belong to this platform
     */
    public String normalize(String input) {
        if (input == null || input.isBlank()) return null;
        String s = input.trim();

        if (this == CHAT && s.matches("[+0-9 ()-]{3,20}")) {          // a plain phone number
            String phone = ReviewOwner.normalizePhone(s);
            if (phone == null || !phone.matches("[6-9]\\d{9}"))
                throw new IllegalArgumentException("WhatsApp number should be a 10-digit mobile number");
            return "https://wa.me/91" + phone;
        }
        if (this == INSTAGRAM && s.matches("@?[A-Za-z0-9._]{1,30}")) {
            return "https://www.instagram.com/" + s.replaceFirst("^@", "") + "/";
        }
        if (!s.matches("(?i)^https?://.*")) s = "https://" + s;
        if (s.length() > 500) throw new IllegalArgumentException(label + " link is too long");

        try {
            URI uri = new URI(s);
            String host = uri.getHost();
            if (host == null) throw new IllegalArgumentException("That doesn't look like your " + label + " link");
            host = host.toLowerCase(Locale.ROOT);
            if (hosts.isEmpty() && host.contains(".")) {
                return "https" + s.substring(s.indexOf(':'));
            }
            for (String h : hosts) {
                if (host.equals(h) || host.endsWith("." + h)) {
                    return "https" + s.substring(s.indexOf(':'));   // always send customers over https
                }
            }
        } catch (java.net.URISyntaxException e) {
            // fall through
        }
        throw new IllegalArgumentException("That doesn't look like your " + label + " link");
    }
}
