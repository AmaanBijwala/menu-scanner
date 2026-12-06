package com.menuscanner.review.dao;

import com.menuscanner.dao.DBConnection;
import com.menuscanner.review.model.ReviewContact;
import com.menuscanner.review.model.ReviewScanner;

import java.sql.*;
import java.util.ArrayList;
import java.util.List;

/** Customers collected by the "join" form on the scan page (for WhatsApp offers later). */
public class ReviewContactDAO {

    private static final String NOW_IST = "(NOW() AT TIME ZONE 'Asia/Kolkata')";

    /**
     * Saves the form. The same phone on the same sticker updates the existing row instead of
     * adding a duplicate. Returns true if this was a new customer.
     */
    public boolean save(ReviewContact c) throws SQLException {
        String sql =
            "INSERT INTO review_contacts (scanner_id, name, age, gender, phone, consent_whatsapp) " +
            "VALUES (?, ?, ?, ?, ?, ?) " +
            "ON CONFLICT (scanner_id, phone) DO UPDATE SET name = EXCLUDED.name, age = EXCLUDED.age, " +
            "  gender = EXCLUDED.gender, consent_whatsapp = EXCLUDED.consent_whatsapp, updated_at = " + NOW_IST + " " +
            "RETURNING (xmax = 0) AS inserted";
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setLong(1, c.getScannerId());
            ps.setString(2, c.getName());
            if (c.getAge() == null) ps.setNull(3, Types.SMALLINT); else ps.setInt(3, c.getAge());
            ps.setString(4, c.getGender());
            ps.setString(5, c.getPhone());
            ps.setBoolean(6, c.isConsentWhatsapp());
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() && rs.getBoolean("inserted");
            }
        }
    }

    /**
     * Owner adds a customer by hand from the dashboard. A phone already on this sticker is left
     * untouched (so a customer's own age/gender are never wiped). Returns false if it was already there.
     */
    public boolean addByOwner(long scannerId, String name, String phone) throws SQLException {
        String sql = "INSERT INTO review_contacts (scanner_id, name, phone, consent_whatsapp) VALUES (?, ?, ?, TRUE) " +
                     "ON CONFLICT (scanner_id, phone) DO NOTHING";
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setLong(1, scannerId);
            ps.setString(2, name);
            ps.setString(3, phone);
            return ps.executeUpdate() == 1;
        }
    }

    /**
     * Bulk upload from the owner's Excel/CSV, in one transaction. A phone already on this sticker
     * is left untouched (the customer's own details win). Returns how many were new.
     */
    public int addAllByOwner(long scannerId, List<ReviewContact> rows) throws SQLException {
        String sql = "INSERT INTO review_contacts (scanner_id, name, age, gender, phone, consent_whatsapp) " +
                     "VALUES (?, ?, ?, ?, ?, TRUE) ON CONFLICT (scanner_id, phone) DO NOTHING";
        int added = 0;
        try (Connection conn = DBConnection.getConnection()) {
            conn.setAutoCommit(false);
            try (PreparedStatement ps = conn.prepareStatement(sql)) {
                for (ReviewContact c : rows) {
                    ps.setLong(1, scannerId);
                    ps.setString(2, c.getName());
                    if (c.getAge() == null) ps.setNull(3, Types.SMALLINT); else ps.setInt(3, c.getAge());
                    ps.setString(4, c.getGender());
                    ps.setString(5, c.getPhone());
                    added += ps.executeUpdate();
                }
                conn.commit();
            } catch (SQLException e) {
                conn.rollback();
                throw e;
            } finally {
                conn.setAutoCommit(true);
            }
        }
        return added;
    }

    /**
     * Owner edits one customer. The join on owner_id means an owner can only change customers of
     * their own stickers. Returns false if no such customer; throws on a duplicate phone (23505).
     */
    public boolean updateByOwner(long contactId, long ownerId, String name, String phone,
                                 Integer age, String gender) throws SQLException {
        String sql = "UPDATE review_contacts c SET name = ?, phone = ?, age = ?, gender = ?, updated_at = " + NOW_IST + " " +
                     "FROM review_scanners s WHERE c.id = ? AND s.id = c.scanner_id AND s.owner_id = ?";
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, name);
            ps.setString(2, phone);
            if (age == null) ps.setNull(3, Types.SMALLINT); else ps.setInt(3, age);
            ps.setString(4, gender);
            ps.setLong(5, contactId);
            ps.setLong(6, ownerId);
            return ps.executeUpdate() == 1;
        }
    }

    /** Owner removes one customer from their VIP Club. */
    public boolean deleteByOwner(long contactId, long ownerId) throws SQLException {
        String sql = "DELETE FROM review_contacts c USING review_scanners s " +
                     "WHERE c.id = ? AND s.id = c.scanner_id AND s.owner_id = ?";
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setLong(1, contactId);
            ps.setLong(2, ownerId);
            return ps.executeUpdate() == 1;
        }
    }

    /** The current business's customers, newest first (sign-ups from a previous business never show). */
    public List<ReviewContact> findForScanner(ReviewScanner scanner) throws SQLException {
        String sql = "SELECT * FROM review_contacts WHERE scanner_id = ? AND created_at >= ? ORDER BY created_at DESC";
        List<ReviewContact> list = new ArrayList<>();
        if (scanner.getAssignedAt() == null) return list;
        try (Connection conn = DBConnection.getConnection();
             PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setLong(1, scanner.getId());
            ps.setObject(2, scanner.getAssignedAt().toLocalDateTime());   // wall-clock IST, like the column
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) list.add(mapRow(rs));
            }
        }
        return list;
    }

    private static ReviewContact mapRow(ResultSet rs) throws SQLException {
        ReviewContact c = new ReviewContact();
        c.setId(rs.getLong("id"));
        c.setScannerId(rs.getLong("scanner_id"));
        c.setName(rs.getString("name"));
        int age = rs.getInt("age");
        c.setAge(rs.wasNull() ? null : age);
        c.setGender(rs.getString("gender"));
        c.setPhone(rs.getString("phone"));
        c.setConsentWhatsapp(rs.getBoolean("consent_whatsapp"));
        c.setCreatedAt(rs.getTimestamp("created_at"));
        return c;
    }
}
