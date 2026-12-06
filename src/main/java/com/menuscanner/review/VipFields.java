package com.menuscanner.review;

import com.menuscanner.review.model.ReviewOwner;

import java.util.Locale;

/**
 * Checks for a VIP Club customer typed or uploaded by the owner (bulk upload and Edit share them).
 * Each check returns the clean value, or throws IllegalArgumentException with a message for the owner.
 */
public final class VipFields {

    private VipFields() {}

    /** Required. 2–100 characters with at least one letter; extra spaces removed. */
    public static String name(String raw) {
        String n = raw == null ? "" : raw.trim().replaceAll("\\s+", " ");
        if (n.isEmpty()) throw new IllegalArgumentException("Name is missing");
        if (n.length() < 2 || n.length() > 100) throw new IllegalArgumentException("Name should be 2 to 100 letters");
        if (!n.matches(".*\\p{L}.*")) throw new IllegalArgumentException("Name should have letters, not only numbers");
        return n;
    }

    /** Required. An Indian mobile: 10 digits starting 6–9; +91, 0, spaces and dashes are fine. */
    public static String phone(String raw) {
        String r = raw == null ? "" : raw.trim();
        if (r.isEmpty()) throw new IllegalArgumentException("Number is missing");
        if (r.matches("\\d+\\.0+")) r = r.substring(0, r.indexOf('.'));       // Excel number cells
        String p = ReviewOwner.normalizePhone(r);
        if (p == null || !p.matches("[6-9]\\d{9}"))
            throw new IllegalArgumentException("Number should be a 10-digit mobile number (" + r + ")");
        return p;
    }

    /** Most call numbers a sticker shows at the top of the scan page. */
    public static final int MAX_CALL_PHONES = 5;

    /**
     * The shop's call numbers from the "+ add number" boxes: empty boxes are skipped, repeats
     * dropped. A mobile (6–9…) or a landline with its STD code (022 2678 1234) is fine.
     * Returns "8369417677,2226781234", or null when there are none.
     */
    public static String callPhones(String[] raw) {
        java.util.LinkedHashSet<String> out = new java.util.LinkedHashSet<>();
        if (raw != null) {
            for (String r : raw) {
                if (r == null || r.isBlank()) continue;
                String p = ReviewOwner.normalizePhone(r.trim());
                if (p == null || !p.matches("[2-9]\\d{9}"))
                    throw new IllegalArgumentException("Call number " + r.trim() + " should be a 10-digit mobile, or a landline with its STD code");
                out.add(p);
            }
        }
        if (out.size() > MAX_CALL_PHONES) throw new IllegalArgumentException("Add at most " + MAX_CALL_PHONES + " call numbers");
        return out.isEmpty() ? null : String.join(",", out);
    }

    /** Optional. Male / Female / Other (M, F, O and any case are fine); null when empty. */
    public static String gender(String raw) {
        String g = raw == null ? "" : raw.trim().toLowerCase(Locale.ROOT);
        return switch (g) {
            case ""                  -> null;
            case "m", "male"         -> "Male";
            case "f", "female"       -> "Female";
            case "o", "other", "others" -> "Other";
            default -> throw new IllegalArgumentException("Gender should be Male, Female or Other (" + raw.trim() + ")");
        };
    }

    /** Optional. A whole number from 5 to 110; null when empty. */
    public static Integer age(String raw) {
        String a = raw == null ? "" : raw.trim();
        if (a.isEmpty()) return null;
        if (a.matches("\\d+\\.0+")) a = a.substring(0, a.indexOf('.'));
        if (!a.matches("\\d{1,3}")) throw new IllegalArgumentException("Age should be a number (" + a + ")");
        int v = Integer.parseInt(a);
        if (v < 5 || v > 110) throw new IllegalArgumentException("Age should be between 5 and 110");
        return v;
    }
}
