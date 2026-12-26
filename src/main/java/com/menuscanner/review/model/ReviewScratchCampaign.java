package com.menuscanner.review.model;

import java.sql.Timestamp;
import java.util.ArrayList;
import java.util.List;

/**
 * A scratch-card campaign. AMOUNT mode gives money off from a fixed set of slabs
 * (e.g. ₹10 × 20, ₹50 × 2, or 10% off × 10, with a minimum bill each) until they run out;
 * OFFER mode shows one of the owner's offer texts on every scratch. An optional end time
 * stops the campaign by itself (e.g. a one-day offer).
 */
public class ReviewScratchCampaign {

    public static final String AMOUNT = "AMOUNT";
    public static final String OFFER  = "OFFER";
    public static final int DEFAULT_WIN_PERCENT = 40;

    private long        id;
    private long        scannerId;
    private String      mode;
    private int         winPercent;
    private Integer     outOf;       // prizes spread over this many eligible customers; null = winPercent
    private int         eligiblePlayed;  // eligible scratches so far (filled for the owner's tab)
    private boolean     active;
    private Timestamp   createdAt;
    private Timestamp   endsAt;      // null = runs until stopped or used up
    private boolean     ended;       // endsAt has passed (read from the DB clock)
    private List<Slab>   slabs  = new ArrayList<>();
    private List<String> offers = new ArrayList<>();

    public boolean isAmountMode()            { return AMOUNT.equals(mode); }

    /** Total rupees the ₹-off slabs started with (% slabs have no fixed rupee value). */
    public int getBudgetTotal() {
        int t = 0;
        for (Slab s : slabs) if (!s.percent) t += s.amount * s.totalCount;
        return t;
    }

    /** Rupees still left to win in the ₹-off slabs. */
    public int getBudgetLeft() {
        int t = 0;
        for (Slab s : slabs) if (!s.percent) t += s.amount * s.remaining;
        return t;
    }

    public int getPrizesTotal() {
        int t = 0;
        for (Slab s : slabs) t += s.totalCount;
        return t;
    }

    public int getPrizesLeft() {
        int t = 0;
        for (Slab s : slabs) t += s.remaining;
        return t;
    }

    /** True when any slab is a % off one, so the owner sees prizes left instead of a ₹ budget. */
    public boolean isHasPercent() {
        for (Slab s : slabs) if (s.percent) return true;
        return false;
    }

    public boolean isUsedUp() { return isAmountMode() && getPrizesLeft() == 0; }

    public long getId()                      { return id; }
    public void setId(long v)                { this.id = v; }
    public long getScannerId()               { return scannerId; }
    public void setScannerId(long v)         { this.scannerId = v; }
    public String getMode()                  { return mode; }
    public void setMode(String v)            { this.mode = v; }
    public int getWinPercent()               { return winPercent; }
    public void setWinPercent(int v)         { this.winPercent = v; }
    public Integer getOutOf()                { return outOf; }
    public void setOutOf(Integer v)          { this.outOf = v; }
    public int getEligiblePlayed()           { return eligiblePlayed; }
    public void setEligiblePlayed(int v)     { this.eligiblePlayed = v; }

    /** Smallest minimum bill among the slabs: a scratch with a bill below it is not one of the "X customers". */
    public int getLowestMinBill() {
        int m = Integer.MAX_VALUE;
        for (Slab s : slabs) m = Math.min(m, s.minBill);
        return m == Integer.MAX_VALUE ? 0 : m;
    }
    public boolean isActive()                { return active; }
    public void setActive(boolean v)         { this.active = v; }
    public Timestamp getCreatedAt()          { return createdAt; }
    public void setCreatedAt(Timestamp v)    { this.createdAt = v; }
    public Timestamp getEndsAt()             { return endsAt; }
    public void setEndsAt(Timestamp v)       { this.endsAt = v; }
    public boolean isEnded()                 { return ended; }
    public void setEnded(boolean v)          { this.ended = v; }
    public List<Slab> getSlabs()             { return slabs; }
    public List<String> getOffers()          { return offers; }

    /** "₹50 off × 2, min bill ₹500" or "10% off × 10, min bill ₹400" */
    public static class Slab {
        private long    id;
        private int     amount;       // rupees, or percent when percent is true
        private boolean percent;
        private int  minBill;
        private int  totalCount;
        private int  remaining;

        public Slab() {}
        public Slab(int amount, boolean percent, int minBill, int count) {
            this.amount = amount; this.percent = percent; this.minBill = minBill; this.totalCount = count; this.remaining = count;
        }

        public String getPrizeText()         { return percent ? amount + "% off" : "₹" + amount + " off"; }
        public boolean isPercent()           { return percent; }
        public void setPercent(boolean v)    { this.percent = v; }

        public long getId()                  { return id; }
        public void setId(long v)            { this.id = v; }
        public int getAmount()               { return amount; }
        public void setAmount(int v)         { this.amount = v; }
        public int getMinBill()              { return minBill; }
        public void setMinBill(int v)        { this.minBill = v; }
        public int getTotalCount()           { return totalCount; }
        public void setTotalCount(int v)     { this.totalCount = v; }
        public int getRemaining()            { return remaining; }
        public void setRemaining(int v)      { this.remaining = v; }
    }

    /** One customer's scratch on one day. */
    public static class Play {
        private long      id;
        private String    phone;
        private String    name;
        private Integer   billAmount;
        private boolean   won;
        private Integer   amount;
        private boolean   percent;     // amount is a percent off the bill
        private String    offerText;
        private String    code;
        private Timestamp redeemedAt;
        private Timestamp createdAt;
        private boolean   already;     // customer had scratched today already (same result shown again)

        /** What the card says under the scratch layer. */
        public String getPrizeText() {
            if (!won) return null;
            if (amount == null) return offerText;
            return percent ? amount + "% off your bill" : "₹" + amount + " off";
        }

        public long getId()                  { return id; }
        public void setId(long v)            { this.id = v; }
        public String getPhone()             { return phone; }
        public void setPhone(String v)       { this.phone = v; }
        public String getName()              { return name; }
        public void setName(String v)        { this.name = v; }
        public Integer getBillAmount()       { return billAmount; }
        public void setBillAmount(Integer v) { this.billAmount = v; }
        public boolean isWon()               { return won; }
        public void setWon(boolean v)        { this.won = v; }
        public Integer getAmount()           { return amount; }
        public void setAmount(Integer v)     { this.amount = v; }
        public boolean isPercent()           { return percent; }
        public void setPercent(boolean v)    { this.percent = v; }
        public String getOfferText()         { return offerText; }
        public void setOfferText(String v)   { this.offerText = v; }
        public String getCode()              { return code; }
        public void setCode(String v)        { this.code = v; }
        public Timestamp getRedeemedAt()     { return redeemedAt; }
        public void setRedeemedAt(Timestamp v) { this.redeemedAt = v; }
        public Timestamp getCreatedAt()      { return createdAt; }
        public void setCreatedAt(Timestamp v) { this.createdAt = v; }
        public boolean isAlready()           { return already; }
        public void setAlready(boolean v)    { this.already = v; }
    }
}
