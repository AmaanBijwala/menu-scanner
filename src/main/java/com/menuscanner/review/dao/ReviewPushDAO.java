package com.menuscanner.review.dao;

import com.menuscanner.dao.DBConnection;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;

/** Firebase push tokens of the owners' Android app (one row per phone/app install). */
public class ReviewPushDAO {

    private static final String NOW_IST = "(NOW() AT TIME ZONE 'Asia/Kolkata')";

    /** The app on this phone is logged in as this owner (a phone moves to the latest login). */
    public void saveToken(long ownerId, String token) throws SQLException {
        String sql = "INSERT INTO review_push_tokens (token, owner_id) VALUES (?, ?) " +
                     "ON CONFLICT (token) DO UPDATE SET owner_id = EXCLUDED.owner_id, last_seen = " + NOW_IST;
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, token);
            ps.setLong(2, ownerId);
            ps.executeUpdate();
        }
    }

    public void deleteToken(String token) throws SQLException {
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement("DELETE FROM review_push_tokens WHERE token = ?")) {
            ps.setString(1, token);
            ps.executeUpdate();
        }
    }

    /** Phones logged in as the owner of this sticker. */
    public List<String> tokensForScanner(long scannerId) throws SQLException {
        String sql = "SELECT t.token FROM review_push_tokens t JOIN review_scanners s ON s.owner_id = t.owner_id WHERE s.id = ?";
        List<String> list = new ArrayList<>();
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setLong(1, scannerId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) list.add(rs.getString(1));
            }
        }
        return list;
    }
}
