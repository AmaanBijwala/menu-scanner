package com.menuscanner.review;

import com.menuscanner.dao.DBConnection;
import com.menuscanner.review.model.ReviewContact;
import com.menuscanner.review.model.ReviewScanner;
import com.menuscanner.review.model.ReviewScratchCampaign;

import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.util.LinkedHashMap;
import java.util.Map;

/**
 * The texts of the owners' push notifications. Every message names the business (so owners with
 * two branches know which one) and opens the matching dashboard tab when tapped.
 */
public final class ReviewNotify {

    private ReviewNotify() {}

    /** "Rahul (28, Male) joined your VIP Club at X" + total, with a WhatsApp welcome button. */
    public static void vipJoined(ReviewScanner s, ReviewContact c) {
        StringBuilder who = new StringBuilder(c.getName());
        if (c.getAge() != null || c.getGender() != null) {
            who.append(" (");
            if (c.getAge() != null) who.append(c.getAge());
            if (c.getAge() != null && c.getGender() != null) who.append(", ");
            if (c.getGender() != null) who.append(c.getGender());
            who.append(")");
        }
        int total = count("SELECT COUNT(*) FROM review_contacts WHERE scanner_id = ? AND created_at >= ?", s);
        boolean canWa = c.getPhone() != null && c.getPhone().matches("\\d{10}");
        String first = firstName(c.getName());
        String body = who + " joined your VIP Club at " + s.getBusinessName() + "."
                + (total > 0 ? "\nYou now have " + total + " VIP member" + (total == 1 ? "" : "s") + " 🎉" : "")
                + (canWa ? "\n👉 Tap \"Send welcome\" to greet " + first + " on WhatsApp." : "");
        Map<String, String> extra = new LinkedHashMap<>();
        if (canWa) {
            extra.put("waLabel", "Send welcome to " + first);
            String text = "Hi " + firstName(c.getName()) + ", thanks for registering with " + s.getBusinessName()
                    + "! 🎉 We'll keep you updated on our latest offers.";
            extra.put("wa", "https://wa.me/91" + c.getPhone() + "?text="
                    + URLEncoder.encode(text, StandardCharsets.UTF_8).replace("+", "%20"));
        }
        PushSender.toStickerOwner(s.getId(), "vip", "New VIP member 👑", body, "customers", extra);
    }

    public static void stampComplete(ReviewScanner s, String name, String reward, String code) {
        PushSender.toStickerOwner(s.getId(), "stamp", "Stamp card complete 🎉",
                firstName(name) + " filled the stamp card at " + s.getBusinessName() + ".\nReward: " + reward
                        + (code == null ? "" : " (code " + code + ")"), "stamp", Map.of());
    }

    /** Win with the bill and, for money-off cards, the budget left after this prize. */
    public static void scratchWin(ReviewScanner s, String name, ReviewScratchCampaign.Play play, ReviewScratchCampaign campaignAfter) {
        StringBuilder body = new StringBuilder(firstName(name) + " won " + play.getPrizeText()
                + " at " + s.getBusinessName() + " (code " + play.getCode() + ")");
        if (play.getBillAmount() != null) body.append("\nBill ₹").append(play.getBillAmount());
        if (campaignAfter != null && campaignAfter.isAmountMode()) {
            body.append(play.getBillAmount() != null ? " · " : "\n");
            if (campaignAfter.isHasPercent()) {
                body.append(campaignAfter.getPrizesLeft()).append(" of ")
                    .append(campaignAfter.getPrizesTotal()).append(" prizes left");
            } else {
                body.append("₹").append(campaignAfter.getBudgetLeft()).append(" of ₹")
                    .append(campaignAfter.getBudgetTotal()).append(" budget left");
            }
        }
        PushSender.toStickerOwner(s.getId(), "scratch", "Scratch card win 🎁", body.toString(), "scratch", Map.of());
    }

    private static int count(String sql, ReviewScanner s) {
        if (s.getAssignedAt() == null) return 0;
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setLong(1, s.getId());
            ps.setObject(2, s.getAssignedAt().toLocalDateTime());
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? rs.getInt(1) : 0;
            }
        } catch (Exception e) {
            return 0;
        }
    }

    static String firstName(String name) {
        if (name == null || name.isBlank()) return "A customer";
        String f = name.trim().split("\\s+")[0];
        return f.length() > 30 ? f.substring(0, 30) : f;
    }
}
