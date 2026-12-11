package com.menuscanner.review.filter;

import jakarta.servlet.*;
import jakarta.servlet.annotation.WebFilter;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;

import java.io.IOException;

/** Guards the Product 2 owner area (/review/*). Only /review/login is open. */
@WebFilter("/review/*")
public class ReviewOwnerAuthFilter implements Filter {

    public static final String SESSION_OWNER_ID = "reviewOwnerId";

    private final com.menuscanner.review.dao.ReviewOwnerDAO ownerDAO = new com.menuscanner.review.dao.ReviewOwnerDAO();

    /** The Android app puts its Firebase token in the tsa_push cookie; remember it for this owner. */
    private void savePushToken(HttpServletRequest req, HttpSession session) {
        String token = pushTokenCookie(req);
        if (token == null || token.equals(session.getAttribute("pushToken"))) return;
        try {
            new com.menuscanner.review.dao.ReviewPushDAO().saveToken((Long) session.getAttribute(SESSION_OWNER_ID), token);
            session.setAttribute("pushToken", token);
        } catch (java.sql.SQLException ignored) {
            // try again on the next page
        }
    }

    public static String pushTokenCookie(HttpServletRequest req) {
        if (req.getCookies() == null) return null;
        for (jakarta.servlet.http.Cookie c : req.getCookies()) {
            if ("tsa_push".equals(c.getName()) && c.getValue() != null && c.getValue().matches("[A-Za-z0-9:_\\-]{20,400}")) {
                return c.getValue();
            }
        }
        return null;
    }

    /** A new session for the owner in a valid app cookie, or null. */
    private HttpSession restoreFromApp(HttpServletRequest req) {
        Long id = com.menuscanner.util.AppLogin.ownerFromCookie(req, oid -> {
            try {
                var o = ownerDAO.findById(oid);
                return o == null ? null : o.getPasswordHash();
            } catch (java.sql.SQLException e) {
                return null;
            }
        });
        if (id == null) return null;
        try {
            var owner = ownerDAO.findById(id);
            HttpSession s = req.getSession(true);
            s.setAttribute(SESSION_OWNER_ID, owner.getId());
            s.setAttribute("reviewOwnerPhone", owner.getPhone());
            s.setMaxInactiveInterval(60 * 60 * 8);
            return s;
        } catch (java.sql.SQLException e) {
            return null;
        }
    }

    @Override
    public void doFilter(ServletRequest request, ServletResponse response, FilterChain chain)
            throws IOException, ServletException {
        HttpServletRequest  req  = (HttpServletRequest)  request;
        HttpServletResponse resp = (HttpServletResponse) response;

        String path = req.getServletPath() + (req.getPathInfo() == null ? "" : req.getPathInfo());
        if ("/review/login".equals(path)) {
            chain.doFilter(request, response);
            return;
        }

        HttpSession session = req.getSession(false);
        if (session == null || session.getAttribute(SESSION_OWNER_ID) == null) {
            session = restoreFromApp(req);                 // Android app: "stay logged in" cookie
        }
        if (session != null && session.getAttribute(SESSION_OWNER_ID) != null) {
            savePushToken(req, session);
            resp.setHeader("Cache-Control", "no-store");   // dashboard pages hold private numbers
            chain.doFilter(request, response);
        } else {
            resp.sendRedirect(req.getContextPath() + "/review/login");
        }
    }
}
