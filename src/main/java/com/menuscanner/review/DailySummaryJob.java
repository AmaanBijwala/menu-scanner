package com.menuscanner.review;

import com.menuscanner.dao.DBConnection;
import jakarta.servlet.ServletContextEvent;
import jakarta.servlet.ServletContextListener;
import jakarta.servlet.annotation.WebListener;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.time.Duration;
import java.time.LocalDate;
import java.time.ZoneId;
import java.time.ZonedDateTime;
import java.util.Map;
import java.util.concurrent.Executors;
import java.util.concurrent.ScheduledExecutorService;
import java.util.concurrent.TimeUnit;

/**
 * 9 PM IST: "Today at X: 23 scans · 4 new VIPs · 2 rewards given" to the owners' app, one per
 * sticker that had any scan today and whose owner has the app. review_push_daily (one row per day)
 * makes sure it goes out once even if the app is redeployed around 9 PM.
 */
@WebListener
public class DailySummaryJob implements ServletContextListener {

    private static final ZoneId IST = ZoneId.of("Asia/Kolkata");
    private static final int HOUR = 21;
    private ScheduledExecutorService timer;

    @Override
    public void contextInitialized(ServletContextEvent e) {
        timer = Executors.newSingleThreadScheduledExecutor(r -> {
            Thread t = new Thread(r, "daily-summary");
            t.setDaemon(true);
            return t;
        });
        ZonedDateTime now = ZonedDateTime.now(IST);
        ZonedDateTime next = now.toLocalDate().atTime(HOUR, 0).atZone(IST);
        if (!next.isAfter(now)) next = next.plusDays(1);
        timer.scheduleAtFixedRate(this::runSafely, Duration.between(now, next).toMillis(),
                TimeUnit.DAYS.toMillis(1), TimeUnit.MILLISECONDS);
    }

    @Override
    public void contextDestroyed(ServletContextEvent e) {
        if (timer != null) timer.shutdownNow();
    }

    private void runSafely() {
        try {
            run(LocalDate.now(IST));
        } catch (Exception ex) {
            System.err.println("[DailySummaryJob] " + ex.getMessage());
        }
    }

    /** Sends today's summary once per day. */
    static void run(LocalDate day) throws Exception {
        try (Connection conn = DBConnection.getConnection()) {
            try (PreparedStatement ps = conn.prepareStatement(
                    "INSERT INTO review_push_daily (day) VALUES (?) ON CONFLICT DO NOTHING")) {
                ps.setObject(1, day);
                if (ps.executeUpdate() == 0) return;                // already sent today
            }
            String sql =
                "SELECT s.id, s.business_name, " +
                " (SELECT COUNT(*) FROM review_scans x WHERE x.scanner_id = s.id AND x.scanned_at::date = ? AND x.scanned_at >= s.assigned_at) AS scans, " +
                " (SELECT COUNT(*) FROM review_contacts x WHERE x.scanner_id = s.id AND x.created_at::date = ? AND x.created_at >= s.assigned_at) AS vips, " +
                " (SELECT COUNT(*) FROM review_stamp_claims x WHERE x.scanner_id = s.id AND x.redeemed_at::date = ?) " +
                " + (SELECT COUNT(*) FROM review_scratch_plays x WHERE x.scanner_id = s.id AND x.redeemed_at::date = ?) AS rewards " +
                "FROM review_scanners s " +
                "WHERE s.business_name IS NOT NULL AND s.is_active = 1 AND s.assigned_at IS NOT NULL " +
                "  AND EXISTS (SELECT 1 FROM review_push_tokens t WHERE t.owner_id = s.owner_id)";
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                for (int i = 1; i <= 4; i++) ps.setObject(i, day);
                try (ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        int scans = rs.getInt("scans"), vips = rs.getInt("vips"), rewards = rs.getInt("rewards");
                        if (scans == 0 && vips == 0 && rewards == 0) continue;
                        String body = scans + " scan" + (scans == 1 ? "" : "s")
                                + " · " + vips + " new VIP" + (vips == 1 ? "" : "s")
                                + " · " + rewards + " reward" + (rewards == 1 ? "" : "s") + " given";
                        PushSender.toStickerOwner(rs.getLong("id"), "summary",
                                "Today at " + rs.getString("business_name") + " 📊", body, "analytics", Map.of());
                    }
                }
            }
        }
    }
}
