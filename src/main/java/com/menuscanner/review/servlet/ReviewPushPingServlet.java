package com.menuscanner.review.servlet;

import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

/**
 * The Android app calls this right after it gets its push token. The work is done by
 * ReviewOwnerAuthFilter, which saves the token from the tsa_push cookie for the logged-in owner;
 * this only answers 204 ("saved") or, without a login, the filter's redirect to the login page.
 */
@WebServlet("/review/push-ping")
public class ReviewPushPingServlet extends HttpServlet {
    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse resp) {
        resp.setStatus(HttpServletResponse.SC_NO_CONTENT);
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse resp) {
        resp.setStatus(HttpServletResponse.SC_NO_CONTENT);
    }
}
