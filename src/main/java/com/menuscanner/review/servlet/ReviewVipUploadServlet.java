package com.menuscanner.review.servlet;

import com.google.gson.Gson;
import com.menuscanner.review.VipFields;
import com.menuscanner.review.dao.ReviewContactDAO;
import com.menuscanner.review.dao.ReviewScannerDAO;
import com.menuscanner.review.filter.ReviewOwnerAuthFilter;
import com.menuscanner.review.model.ReviewContact;
import com.menuscanner.review.model.ReviewScanner;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.MultipartConfig;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.Part;
import org.apache.commons.csv.CSVFormat;
import org.apache.commons.csv.CSVParser;
import org.apache.commons.csv.CSVRecord;
import org.apache.poi.ss.usermodel.*;

import java.io.IOException;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.nio.charset.StandardCharsets;
import java.sql.SQLException;
import java.util.*;

/**
 * VIP Club bulk upload from the owner dashboard: an Excel (.xlsx/.xls) or CSV file with the
 * columns Name, Number (both required), Gender and Age (optional), in any order.
 * <pre>
 * GET  /review/vip-upload?sample=1     a sample CSV to fill in
 * POST /review/vip-upload              multipart "file" + "scanner" → JSON
 *      {added, existing, errors:[{row, msg}], error}
 * </pre>
 * Good rows are saved and bad rows are listed with their row number. A number already in the
 * VIP Club is left as it is (counted as "existing"), so a customer's own details are never overwritten.
 */
@WebServlet("/review/vip-upload")
@MultipartConfig(maxFileSize = 5L * 1024 * 1024, maxRequestSize = 6L * 1024 * 1024)
public class ReviewVipUploadServlet extends HttpServlet {

    private static final int MAX_ROWS = 5000;

    private final ReviewScannerDAO scannerDAO = new ReviewScannerDAO();
    private final ReviewContactDAO contactDAO = new ReviewContactDAO();
    private final Gson gson = new Gson();

    static class RowError {
        final int row; final String msg;
        RowError(int row, String msg) { this.row = row; this.msg = msg; }
    }

    static class Result {
        int added, existing;
        List<RowError> errors = new ArrayList<>();
        String error;
    }

    /** Which column holds what, from the header row. */
    private static final class Cols { int name = -1, phone = -1, gender = -1, age = -1; }

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) throws IOException {
        resp.setContentType("text/csv;charset=UTF-8");
        resp.setHeader("Content-Disposition", "attachment; filename=\"vip-club-sample.csv\"");
        var out = resp.getWriter();
        out.write('﻿');
        out.write("Name,Number,Gender,Age\r\n");
        out.write("Sameer Shaikh,9876543210,Male,28\r\n");
        out.write("Imran Ansari,9123456780,,\r\n");
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws ServletException, IOException {
        resp.setContentType("application/json;charset=UTF-8");
        Result r = new Result();
        long ownerId = (Long) req.getSession().getAttribute(ReviewOwnerAuthFilter.SESSION_OWNER_ID);
        try {
            ReviewScanner target = null;
            String sid = req.getParameter("scanner");
            for (ReviewScanner s : scannerDAO.findByOwner(ownerId)) {
                if (String.valueOf(s.getId()).equals(sid)) target = s;
            }
            if (target == null) { r.error = "That sticker isn't linked to your account."; write(resp, r); return; }

            Part part;
            try {
                part = req.getPart("file");
            } catch (IllegalStateException tooBig) {
                r.error = "The file is too big. Keep it under 5 MB."; write(resp, r); return;
            }
            if (part == null || part.getSize() == 0) { r.error = "Please choose a file."; write(resp, r); return; }
            String fileName = String.valueOf(part.getSubmittedFileName()).toLowerCase(Locale.ROOT);

            List<String[]> rows;
            try (InputStream in = part.getInputStream()) {
                if (fileName.endsWith(".csv")) rows = readCsv(in);
                else if (fileName.endsWith(".xlsx") || fileName.endsWith(".xls")) rows = readExcel(in);
                else { r.error = "Please upload an Excel (.xlsx) or CSV file."; write(resp, r); return; }
            } catch (Exception e) {
                r.error = "Could not read that file. Save it as .xlsx or .csv and try again."; write(resp, r); return;
            }

            // Header: the first row that isn't empty
            int h = 0;
            while (h < rows.size() && isBlank(rows.get(h))) h++;
            if (h == rows.size()) { r.error = "The file is empty."; write(resp, r); return; }
            Cols cols = headers(rows.get(h));
            if (cols.name < 0 || cols.phone < 0) {
                r.error = "The first row must have the column names: Name, Number, Gender, Age. Download the sample to see how.";
                write(resp, r); return;
            }
            if (rows.size() - h - 1 > MAX_ROWS) {
                r.error = "Too many rows. Upload at most " + MAX_ROWS + " customers at a time."; write(resp, r); return;
            }

            List<ReviewContact> good = new ArrayList<>();
            Map<String, Integer> seen = new HashMap<>();      // phone → row number, to catch repeats in the file
            for (int i = h + 1; i < rows.size(); i++) {
                String[] row = rows.get(i);
                if (isBlank(row)) continue;
                int rowNo = i + 1;                             // as Excel shows it
                try {
                    ReviewContact c = new ReviewContact();
                    c.setScannerId(target.getId());
                    c.setName(VipFields.name(cell(row, cols.name)));
                    c.setPhone(VipFields.phone(cell(row, cols.phone)));
                    c.setGender(cols.gender < 0 ? null : VipFields.gender(cell(row, cols.gender)));
                    c.setAge(cols.age < 0 ? null : VipFields.age(cell(row, cols.age)));
                    Integer first = seen.putIfAbsent(c.getPhone(), rowNo);
                    if (first != null) throw new IllegalArgumentException("Same number as row " + first);
                    good.add(c);
                } catch (IllegalArgumentException e) {
                    r.errors.add(new RowError(rowNo, e.getMessage()));
                }
            }
            if (good.isEmpty() && r.errors.isEmpty()) { r.error = "No customers found under the column names."; write(resp, r); return; }

            if (!good.isEmpty()) {
                r.added    = contactDAO.addAllByOwner(target.getId(), good);
                r.existing = good.size() - r.added;
            }
            write(resp, r);
        } catch (SQLException e) {
            getServletContext().log("VIP upload failed", e);
            r.error = "Something went wrong while saving. Please try again.";
            write(resp, r);
        }
    }

    private void write(HttpServletResponse resp, Result r) throws IOException {
        resp.getWriter().write(gson.toJson(r));
    }

    /** Header names in any case/order; a few common names for each column. */
    private static Cols headers(String[] row) {
        Cols c = new Cols();
        for (int i = 0; i < row.length; i++) {
            String k = row[i] == null ? "" : row[i].trim().toLowerCase(Locale.ROOT)
                    .replace("﻿", "").replaceAll("[^a-z ]", "").replaceAll("\\s+", " ").trim();
            switch (k) {
                case "name", "customer name", "full name", "customer" -> { if (c.name < 0) c.name = i; }
                case "number", "mobile", "mobile number", "mobile no", "phone", "phone number", "phone no",
                     "whatsapp", "whatsapp number", "whatsapp no", "contact", "contact number", "contact no" -> { if (c.phone < 0) c.phone = i; }
                case "gender", "sex" -> { if (c.gender < 0) c.gender = i; }
                case "age" -> { if (c.age < 0) c.age = i; }
                default -> { }
            }
        }
        return c;
    }

    private static List<String[]> readCsv(InputStream in) throws IOException {
        List<String[]> rows = new ArrayList<>();
        try (CSVParser p = CSVFormat.DEFAULT.builder().setIgnoreSurroundingSpaces(true).build()
                .parse(new InputStreamReader(in, StandardCharsets.UTF_8))) {
            for (CSVRecord rec : p) {
                String[] row = new String[rec.size()];
                for (int i = 0; i < rec.size(); i++) row[i] = rec.get(i);
                rows.add(row);
                if (rows.size() > MAX_ROWS + 50) break;
            }
        }
        return rows;
    }

    private static List<String[]> readExcel(InputStream in) throws IOException {
        List<String[]> rows = new ArrayList<>();
        DataFormatter fmt = new DataFormatter(Locale.ENGLISH);
        try (Workbook wb = WorkbookFactory.create(in)) {
            Sheet sheet = wb.getSheetAt(0);
            FormulaEvaluator eval = wb.getCreationHelper().createFormulaEvaluator();
            int last = Math.min(sheet.getLastRowNum(), MAX_ROWS + 50);
            for (int i = 0; i <= last; i++) {
                Row row = sheet.getRow(i);
                if (row == null) { rows.add(new String[0]); continue; }
                String[] vals = new String[Math.max(row.getLastCellNum(), 0)];
                for (int j = 0; j < vals.length; j++) {
                    Cell cell = row.getCell(j);
                    if (cell == null) { vals[j] = ""; continue; }
                    // Long numbers (phones) as plain digits, not 9.87E+09
                    if (cell.getCellType() == CellType.NUMERIC && !DateUtil.isCellDateFormatted(cell)) {
                        double d = cell.getNumericCellValue();
                        vals[j] = d == Math.rint(d) ? String.valueOf((long) d) : String.valueOf(d);
                    } else {
                        vals[j] = fmt.formatCellValue(cell, eval);
                    }
                }
                rows.add(vals);
            }
        }
        return rows;
    }

    private static String cell(String[] row, int i) {
        return i < row.length && row[i] != null ? row[i] : "";
    }

    private static boolean isBlank(String[] row) {
        for (String v : row) if (v != null && !v.isBlank()) return false;
        return true;
    }
}
