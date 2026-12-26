<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ taglib prefix="c"   uri="jakarta.tags.core" %>
<%@ taglib prefix="fn"  uri="jakarta.tags.functions" %>
<%@ taglib prefix="fmt" uri="jakarta.tags.fmt" %>
<c:set var="ctx" value="${pageContext.request.contextPath}"/>
<c:set var="selfQs" value="scanner=${current.id}"/>
<%-- adminView: the super admin's read-only copy (/admin/review-view); every form is hidden there --%>
<c:set var="dash" value="${ctx}${adminView ? '/admin/review-view' : '/review/dashboard'}"/>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <meta name="robots" content="noindex">
    <title><c:out value="${empty current ? 'Review QR' : current.businessName}"/> — Review QR Dashboard</title>
    <link rel="preconnect" href="https://fonts.googleapis.com">
    <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700;800;900&display=swap" rel="stylesheet">
    <link rel="stylesheet" href="${ctx}/css/style.css?v=3">
    <style>
        :root {
            --bar: #3987e5;          /* single series colour (validated dark-surface blue) */
            --bar-dim: #2a4a72;
            --line: rgba(255,255,255,0.08);
        }
        body { background: var(--surface); }
        .topbar {
            position: sticky; top: 0; z-index: 50; display: flex; align-items: center; justify-content: space-between; gap: .75rem;
            padding: .8rem 1.25rem; background: rgba(19,19,19,.9); backdrop-filter: blur(10px); border-bottom: 1px solid var(--line);
        }
        .ob-brand { display: flex; align-items: center; gap: .6rem; min-width: 0; }
        .ob-brand .logo { width: 34px; height: 34px; border-radius: 10px; display: grid; place-items: center; font-weight: 900; color: #fff; flex: none;
                       background: conic-gradient(#4285F4 0 25%, #EA4335 0 50%, #FBBC05 0 75%, #34A853 0); }
        .ob-brand .logo span { width: 26px; height: 26px; border-radius: 7px; background: var(--surface); display: grid; place-items: center; font-size: .9rem; color: #FBBC05; }
        .ob-brand b { display: block; font-size: .95rem; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
        .ob-brand small { display: block; font-size: .7rem; color: var(--on-surface-muted); }
        .logout { background: none; border: 1px solid var(--line); color: var(--on-surface-muted); padding: .4rem .8rem; border-radius: .5rem; font-size: .78rem; cursor: pointer; font-family: inherit; }
        .logout:hover { color: var(--on-surface); border-color: var(--on-surface-muted); }

        .wrap { max-width: 980px; margin: 0 auto; padding: 1.25rem 1rem 4rem; }
        .row-between { display: flex; align-items: center; justify-content: space-between; gap: .75rem; flex-wrap: wrap; }

        .switcher select { background: var(--surface-container); color: var(--on-surface); border: 1px solid var(--line); border-radius: .6rem; padding: .5rem .75rem; font-family: inherit; font-size: .85rem; }

        .tabs { display: flex; flex-wrap: wrap; gap: .25rem; background: var(--surface-container); border: 1px solid var(--line); padding: .25rem; border-radius: .8rem; margin: 1rem 0 1.25rem; }
        .tabs a { flex: 1 1 auto; text-align: center; padding: .6rem .5rem; border-radius: .6rem; font-size: .88rem; font-weight: 600; color: var(--on-surface-muted); text-decoration: none; }
        .tabs a.on { background: var(--surface-container-highest); color: var(--on-surface); }

        .panel { background: var(--surface-container); border: 1px solid var(--line); border-radius: 1rem; padding: 1.1rem 1.15rem; margin-bottom: 1rem; }
        .panel h2 { font-size: 1rem; margin: 0 0 .2rem; }
        .panel .hint { font-size: .78rem; color: var(--on-surface-muted); margin: 0 0 1rem; line-height: 1.5; }

        /* Month nav */
        .month-nav { display: flex; align-items: center; gap: .5rem; }
        .month-nav a, .month-nav span.dis { width: 34px; height: 34px; display: grid; place-items: center; border-radius: .6rem; border: 1px solid var(--line); color: var(--on-surface); text-decoration: none; font-weight: 700; }
        .month-nav span.dis { opacity: .3; }
        .month-nav strong { min-width: 9.5rem; text-align: center; font-size: .95rem; }

        /* KPI tiles */
        .kpis { display: grid; grid-template-columns: repeat(3, 1fr); gap: .75rem; margin: 1rem 0; }
        .kpi { background: var(--surface-container); border: 1px solid var(--line); border-radius: 1rem; padding: 1rem; min-width: 0; }
        .kpi .lbl { font-size: .74rem; color: var(--on-surface-muted); font-weight: 600; }
        .kpi .num { font-size: 2rem; font-weight: 800; line-height: 1.1; margin-top: .25rem; font-variant-numeric: tabular-nums; }
        .kpi .delta { font-size: .74rem; color: var(--on-surface-muted); margin-top: .2rem; }
        .kpi .app-name { display: flex; align-items: center; gap: .45rem; font-size: 1.15rem; font-weight: 800; margin-top: .45rem; }
        .kpi .pi { width: 22px; height: 22px; flex: none; }

        /* Column charts */
        .cols { display: flex; align-items: flex-end; gap: 3px; height: 160px; padding-top: 1.4rem; border-bottom: 1px solid var(--line); }
        .cols.short { height: 120px; gap: 6px; }
        .col { flex: 1; height: 100%; display: flex; align-items: flex-end; position: relative; outline: none; cursor: default; }
        .col i { display: block; width: 100%; background: var(--bar); border-radius: 4px 4px 0 0; min-height: 0; transition: filter .15s; }
        .col.zero i { height: 2px !important; background: var(--bar-dim); border-radius: 2px; }
        .col:hover i, .col:focus i { filter: brightness(1.25); }
        .col .tip {
            position: absolute; bottom: calc(100% + 6px); left: 50%; transform: translateX(-50%);
            background: #f0efec; color: #0b0b0b; font-size: .72rem; font-weight: 600; white-space: nowrap;
            padding: .3rem .5rem; border-radius: .4rem; pointer-events: none; display: none; z-index: 5;
            box-shadow: 0 4px 14px rgba(0,0,0,.4);
        }
        .col:hover .tip, .col:focus .tip { display: block; }
        /* Edge bars: anchor the tooltip inwards so it never runs off the screen */
        .col:nth-child(-n+4) .tip      { left: 0; transform: none; }
        .col:nth-last-child(-n+4) .tip { left: auto; right: 0; transform: none; }
        .cols:not(.short) .col:nth-child(-n+8) .tip      { left: 0; transform: none; }
        .cols:not(.short) .col:nth-last-child(-n+8) .tip { left: auto; right: 0; transform: none; }
        .xlabels { display: flex; gap: 3px; margin-top: .35rem; }
        .xlabels.short { gap: 6px; }
        .xlabels span { flex: 1; text-align: center; font-size: .64rem; color: var(--on-surface-muted); min-width: 0; overflow: visible; white-space: nowrap; }
        .two { display: grid; grid-template-columns: 1fr 1fr; gap: 1rem; }

        /* App rows */
        .apps { display: grid; gap: .85rem; }
        .app-row { display: grid; grid-template-columns: 28px 1fr auto; align-items: center; gap: .3rem .7rem; }
        .app-row .pi { width: 26px; height: 26px; grid-row: span 2; }
        .app-row .nm { font-size: .88rem; font-weight: 600; }
        .app-row .nm small { color: var(--on-surface-muted); font-weight: 500; }
        .app-row .val { font-weight: 800; font-variant-numeric: tabular-nums; grid-row: span 2; font-size: 1.1rem; }
        .track { height: 10px; background: rgba(255,255,255,.05); border-radius: 0 4px 4px 0; overflow: hidden; }
        .track i { display: block; height: 100%; background: var(--bar); border-radius: 0 4px 4px 0; min-width: 2px; }

        .empty { text-align: center; padding: 2rem 1rem; color: var(--on-surface-muted); font-size: .9rem; }
        .empty b { display: block; font-size: 2rem; margin-bottom: .4rem; }
        details.tbl { margin-top: .75rem; font-size: .78rem; color: var(--on-surface-muted); }
        details.tbl summary { cursor: pointer; }
        details.tbl table { width: 100%; border-collapse: collapse; margin-top: .5rem; }
        details.tbl td, details.tbl th { padding: .3rem .4rem; border-bottom: 1px solid var(--line); text-align: left; }
        details.tbl td:last-child, details.tbl th:last-child { text-align: right; font-variant-numeric: tabular-nums; }

        .report { width: 100%; min-height: 170px; background: var(--surface-container-low); color: var(--on-surface); border: 1px solid var(--line); border-radius: .6rem; padding: .75rem; font-family: inherit; font-size: .85rem; resize: vertical; }
        .btns { display: flex; gap: .6rem; flex-wrap: wrap; margin-top: .75rem; }
        .btn-wa { background: #25d366; color: #fff; border: none; }

        /* Links form */
        .flow { display: flex; align-items: center; gap: .6rem; padding: .8rem .9rem; border-radius: .8rem; background: var(--surface-container-low); border: 1px dashed var(--line); font-size: .85rem; margin-bottom: 1rem; }
        .flow b { color: var(--on-surface); }
        .link-field { display: grid; grid-template-columns: 42px 1fr; gap: .25rem .75rem; align-items: center; margin-bottom: 1rem; }
        .link-field .ic { width: 42px; height: 42px; border-radius: 12px; background: #fff; display: grid; place-items: center; grid-row: span 2; }
        .link-field .ic .pi { width: 24px; height: 24px; }
        .link-field label { font-size: .82rem; font-weight: 600; margin: 0; }
        .link-field input { width: 100%; padding: .65rem .85rem; background: var(--surface-container-lowest); border: 1px solid transparent;
                            border-radius: var(--radius-lg); font-size: .9rem; color: var(--on-surface); font-family: inherit; }
        .link-field input::placeholder { color: var(--on-surface-muted); }
        .link-field input:focus { outline: none; border-color: rgba(245,124,0,.45); box-shadow: 0 0 0 3px rgba(245,124,0,.08); }
        .ord-list { list-style: none; margin: 0 0 1.2rem; padding: 0; display: grid; gap: .4rem; }
        .ord-list li { display: flex; align-items: center; gap: .6rem; padding: .5rem .6rem; border-radius: 12px;
                       background: var(--surface-container-lowest); font-size: .86rem; font-weight: 600; }
        .ord-list li.off { opacity: .5; }
        .ord-list .n { width: 1.4rem; text-align: center; color: var(--on-surface-muted); }
        .ord-list .pi, .ord-list .em { width: 22px; height: 22px; font-size: 1.05rem; line-height: 22px; text-align: center; }
        .ord-list small { font-weight: 400; color: var(--on-surface-muted); }
        .ord-move { margin-left: auto; display: inline-flex; gap: .3rem; }
        .ord-move button { width: 32px; height: 30px; border-radius: 8px; border: 1px solid rgba(0,0,0,.12);
                           background: #fff; cursor: pointer; font-size: .9rem; }
        .ord-move button:disabled { opacity: .3; cursor: default; }
        .link-field .fh { grid-column: 2; font-size: .72rem; color: var(--on-surface-muted); line-height: 1.45; }
        .state { font-size: .7rem; font-weight: 700; padding: .2rem .55rem; border-radius: 999px; letter-spacing: .04em; }
        .state.live { background: rgba(34,197,94,.15); color: #22c55e; }
        .state.paused { background: rgba(239,68,68,.12); color: #ef4444; }

        .greet { margin: .25rem 0; }
        .greet h1 { font-size: 1.5rem; font-weight: 800; letter-spacing: -.02em; margin: 0; }
        .greet p { margin: .15rem 0 0; font-size: .85rem; color: var(--on-surface-muted); }
        .greet .sid { display: inline-flex; align-items: center; gap: .4rem; margin-top: .55rem; padding: .3rem .75rem;
                      border-radius: 999px; background: #f1ecf7; color: var(--on-surface-muted); font-size: .76rem; }
        .greet .sid b { color: #5b3fa8; font-weight: 800; letter-spacing: .04em; }
        .greet .wave { display: inline-block; transform-origin: 70% 70%; animation: wave 2.4s .4s ease-in-out 2; }
        @keyframes wave { 0%,60%,100% { transform: rotate(0); } 10%,30% { transform: rotate(16deg); } 20%,40% { transform: rotate(-10deg); } }

        /* VIP Club list */
        .kpis.vip-kpis { grid-template-columns: 1fr; }
        .tbl-wrap { overflow-x: auto; margin-top: .5rem; }
        /* Rewards tab */
        .rw-inline { display: flex; gap: .5rem; flex-wrap: wrap; }
        .rw-inline input { flex: 1; min-width: 150px; padding: .65rem .8rem; border-radius: .6rem; border: 1px solid var(--line); background: var(--surface-container); color: var(--on-surface); font: inherit; font-size: 1rem; }
        .rw-grid { display: grid; grid-template-columns: 160px 1fr; gap: 0 .75rem; align-items: end; }
        .rw-grid .form-group { margin-bottom: .75rem; }
        .rw-grid .rw-check, .rw-grid button { grid-column: 1 / -1; justify-self: start; }
        .rw-check { display: flex; align-items: center; gap: .5rem; font-size: .86rem; margin-bottom: .75rem; cursor: pointer; }
        .rw-check input { width: 18px; height: 18px; accent-color: #22c55e; }
        .rw-new { margin-top: 1rem; border-top: 1px solid var(--line); padding-top: .8rem; }
        .rw-new summary { cursor: pointer; font-weight: 700; font-size: .92rem; }
        .rw-modes { display: flex; gap: .5rem; margin: .8rem 0 .4rem; }
        .rw-modes label { flex: 1; }
        .rw-modes input { position: absolute; opacity: 0; }
        .rw-modes span { display: block; text-align: center; padding: .65rem; border-radius: .7rem; border: 1px solid var(--line); cursor: pointer; font-weight: 600; font-size: .88rem; }
        .rw-modes input:checked + span { border-color: #7b4bff; background: rgba(123,75,255,.1); color: #7b4bff; }
        .rw-slab { display: grid; grid-template-columns: 1.1fr 1fr 1fr 1fr; gap: .5rem; margin-bottom: .5rem; }
        @media (max-width: 520px) { .rw-slab { grid-template-columns: 1fr 1fr; } }
        .rw-ends { display: grid; grid-template-columns: 1fr 1fr; gap: .5rem; }
        .rw-ends select { width: 100%; padding: .6rem .5rem; border-radius: .55rem; border: 1px solid var(--line); background: var(--surface-container); color: var(--on-surface); font: inherit; font-size: .95rem; }
        .rw-ends select:disabled { opacity: .5; }
        .rw-slab select { display: block; width: 100%; margin-top: .2rem; padding: .55rem .4rem; border-radius: .55rem; border: 1px solid var(--line); background: var(--surface-container); color: var(--on-surface); font: inherit; font-size: .95rem; }
        .rw-slab label { font-size: .72rem; font-weight: 600; color: var(--on-surface-muted); }
        .rw-slab input, #offerRows textarea { display: block; width: 100%; margin-top: .2rem; padding: .55rem .65rem; border-radius: .55rem; border: 1px solid var(--line); background: var(--surface-container); color: var(--on-surface); font: inherit; font-size: .95rem; }
        #offerRows textarea { margin: 0 0 .5rem; resize: vertical; }
        .rw-offers { margin: .4rem 0; padding-left: 1.1rem; font-size: .9rem; }
        .rw-offers li { margin-bottom: .25rem; }
        @media (max-width: 520px) { .rw-grid { grid-template-columns: 1fr; } }
        table.contacts { width: 100%; border-collapse: collapse; font-size: .86rem; }
        table.contacts th { text-align: left; font-size: .72rem; font-weight: 600; color: var(--on-surface-muted); padding: .5rem .6rem; border-bottom: 1px solid var(--line); white-space: nowrap; }
        table.contacts td { padding: .65rem .6rem; border-bottom: 1px solid var(--line); white-space: nowrap; }
        table.contacts td a { color: #25d366; font-weight: 600; }
        table.contacts td.when { color: var(--on-surface-muted); font-size: .78rem; }
        .tabs a { white-space: nowrap; }
        table.contacts .ck { width: 1%; padding-right: 0; }
        table.contacts input[type=checkbox], #selAll { width: 18px; height: 18px; accent-color: #25d366; cursor: pointer; }
        .sel-bar { display: flex; align-items: center; justify-content: space-between; gap: .75rem; margin-top: .75rem; font-size: .85rem; color: var(--on-surface-muted); }
        .sel-bar .btn:disabled { opacity: .45; cursor: not-allowed; }
        .add-vip { display: grid; grid-template-columns: 1fr 1fr auto; gap: .5rem .75rem; align-items: end; padding: .9rem; margin: .5rem 0 1rem; border-radius: .8rem; background: var(--surface-container-low); border: 1px dashed var(--line); }
        .add-vip[hidden], .panel[hidden], .vip-upload[hidden] { display: none; }
        .vip-upload { padding: .9rem; margin: .5rem 0 1rem; border-radius: .8rem; background: var(--surface-container-low); border: 1px dashed var(--line); }
        .vip-upload .row { display: flex; gap: .6rem; flex-wrap: wrap; align-items: center; }
        .vip-upload input[type=file] { flex: 1; min-width: 200px; font-size: .85rem; }
        .up-result { margin-top: .8rem; font-size: .85rem; }
        .up-result ul { margin: .4rem 0 0; padding-left: 1.1rem; max-height: 220px; overflow-y: auto; color: var(--on-surface-muted); }
        table.contacts td.act { text-align: right; }
        table.contacts td.act form { display: inline; }
        .icon-btn { border: 1px solid var(--line); background: transparent; color: var(--on-surface); border-radius: 8px;
                    padding: .3rem .55rem; font-size: .8rem; cursor: pointer; }
        .icon-btn.del { color: #f87171; }
        dialog.vip-edit { border: 0; border-radius: 1rem; padding: 1.2rem; width: min(420px, calc(100vw - 32px));
                          background: var(--surface-container, #1f1f23); color: var(--on-surface); }
        dialog.vip-edit::backdrop { background: rgba(0,0,0,.55); }
        dialog.vip-edit .two-col { display: grid; grid-template-columns: 1fr 1fr; gap: .6rem; }
        dialog.vip-edit select { width: 100%; padding: .6rem; border-radius: .6rem; background: var(--surface-container-lowest); color: var(--on-surface); border: 1px solid var(--line); }
        .add-vip .form-group { margin: 0; }
        .wa-bubble { margin-top: .35rem; padding: .7rem .85rem; border-radius: .2rem .9rem .9rem .9rem; background: #dcf8c6; color: #111; font-size: .88rem; line-height: 1.45; word-break: break-word; max-width: 420px; }
        #msgPreview { white-space: pre-wrap; }
        .wa-photo { position: relative; margin: -.4rem -.55rem .6rem; }
        .wa-photo[hidden], .wa-link[hidden] { display: none; }
        .wa-photo img { display: block; width: 100%; max-height: 320px; object-fit: cover; border-radius: .6rem; }
        .photo-x { position: absolute; top: .4rem; right: .4rem; width: 30px; height: 30px; border-radius: 50%; border: none;
                   background: rgba(0,0,0,.6); color: #fff; font-size: .85rem; cursor: pointer; }
        .wa-link { margin-top: .5rem; color: #075e54; font-size: .82rem; }
        .attach { display: flex; align-items: center; gap: .75rem; flex-wrap: wrap; margin-top: .6rem; }
        .attach-note { font-size: .75rem; color: var(--on-surface-muted); }
        .attach-note.err { color: #ef4444; }
        .queue { list-style: none; margin: .5rem 0 0; padding: 0; }
        .queue li { display: flex; align-items: center; gap: .75rem; padding: .65rem .2rem; border-bottom: 1px solid var(--line); font-size: .88rem; }
        .queue li .who { flex: 1; min-width: 0; }
        .queue li .who small { display: block; color: var(--on-surface-muted); font-size: .75rem; }
        .queue li.sent { opacity: .55; }
        .queue li.sent .btn-wa { background: transparent; color: #22c55e; border: 1px solid rgba(34,197,94,.4); }
        .history { list-style: none; margin: .5rem 0 0; padding: 0; }
        .history li { display: flex; align-items: center; gap: .75rem; padding: .7rem .2rem; border-bottom: 1px solid var(--line); font-size: .86rem; }
        .history .who { flex: 1; min-width: 0; }
        .history .msg { overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
        .history small { display: block; color: var(--on-surface-muted); font-size: .75rem; margin-top: .15rem; }
        .history .btn { padding: .4rem .8rem; font-size: .8rem; }
        .queue-error { color: #ef4444; font-size: .82rem; margin-top: .5rem; }

        @media (max-width: 640px) {
            .kpis.vip-kpis .kpi:first-child { grid-column: auto; }
            .tabs a { font-size: .78rem; padding: .6rem .3rem; }
            .kpis { grid-template-columns: 1fr 1fr; }
            .kpis .kpi:first-child { grid-column: span 2; }
            .two { grid-template-columns: 1fr; }
            .add-vip { grid-template-columns: 1fr; }
            .cols { gap: 2px; }
            .xlabels { gap: 2px; }
        }
    </style>
</head>
<body>

<header class="topbar">
    <div class="ob-brand">
        <div class="logo" aria-hidden="true"><span>&#9733;</span></div>
        <div style="min-width:0">
            <b><c:out value="${empty current ? 'Review QR' : current.businessName}"/></b>
            <small>Review QR dashboard</small>
        </div>
    </div>
    <c:choose>
        <c:when test="${adminView}"><a class="logout" href="${ctx}/admin/review-scanners">&lsaquo; Admin</a></c:when>
        <c:otherwise>
            <form method="post" action="${ctx}/review/logout">
                <button class="logout" type="submit">Log out</button>
            </form>
        </c:otherwise>
    </c:choose>
</header>

<div class="wrap">
    <div class="greet">
        <c:choose>
            <c:when test="${adminView}">
                <h1>Super admin view</h1>
                <p>Read-only. Pick any client below to see their dashboard exactly as they do.</p>
            </c:when>
            <c:otherwise>
                <h1>Hi<c:if test="${not empty ownerFirstName}"> <c:out value="${ownerFirstName}"/></c:if> <span class="wave" aria-hidden="true">&#128075;</span></h1>
                <p>Here's how your QR is doing.</p>
            </c:otherwise>
        </c:choose>
        <c:if test="${not empty current}">
            <div class="sid" title="Share this ID with Bijwala Solutions when you need help">Your scanner unique ID <b><c:out value="${current.stickerNo}"/></b></div>
        </c:if>
    </div>
    <c:if test="${not empty loadError}"><div class="alert alert-error"><c:out value="${loadError}"/></div></c:if>

    <c:choose>
    <c:when test="${empty current}">
        <div class="panel empty">
            <b>&#128279;</b>
            No QR sticker is linked to your account yet.<br>Please contact the person who set up your account.
        </div>
    </c:when>
    <c:otherwise>

    <c:if test="${adminView or fn:length(scanners) > 1}">
        <form class="switcher row-between" method="get" action="${dash}">
            <input type="hidden" name="tab" value="${tab}">
            <input type="hidden" name="month" value="${month}">
            <label for="sw" style="font-size:.8rem;color:var(--on-surface-muted)">${adminView ? 'Client' : 'Sticker'}</label>
            <select id="sw" name="scanner" onchange="this.form.submit()">
                <c:forEach var="s" items="${scanners}">
                    <option value="${s.id}" ${s.id == current.id ? 'selected' : ''}><c:out value="${s.stickerNo}"/> · <c:out value="${s.businessName}"/></option>
                </c:forEach>
            </select>
        </form>
    </c:if>

    <nav class="tabs">
        <a href="${dash}?tab=analytics&${selfQs}" class="${tab eq 'analytics' ? 'on' : ''}">&#128202; Analytics</a>
        <a href="${dash}?tab=customers&${selfQs}" class="${tab eq 'customers' ? 'on' : ''}">&#128081; VIP Club</a>
        <a href="${dash}?tab=links&${selfQs}" class="${tab eq 'links' ? 'on' : ''}">&#128279; Links &amp; settings</a>
        <%-- 4th and 5th tabs only for clients the super admin gave these features --%>
        <c:if test="${current.stampAllowed}">
            <a href="${dash}?tab=stamp&${selfQs}" class="${tab eq 'stamp' ? 'on' : ''}">&#11088; Stamp card</a>
        </c:if>
        <c:if test="${current.scratchAllowed}">
            <a href="${dash}?tab=scratch&${selfQs}" class="${tab eq 'scratch' ? 'on' : ''}">&#127873; Scratch card</a>
        </c:if>
    </nav>

    <%-- ═══════════════════════ VIP CLUB (customers) ═══════════════════════ --%>
    <c:if test="${tab eq 'customers'}">
        <div class="kpis vip-kpis">
            <div class="kpi">
                <div class="lbl">VIP Club members</div>
                <div class="num">${fn:length(contacts)}</div>
                <div class="delta">Customers who left their WhatsApp number</div>
            </div>
        </div>

        <c:if test="${param.vipAdded eq '1'}"><div class="alert alert-success">Customer added to your VIP Club.</div></c:if>
        <c:if test="${param.vipSaved eq '1'}"><div class="alert alert-success">Customer details saved.</div></c:if>
        <c:if test="${param.vipDeleted eq '1'}"><div class="alert alert-success">Customer removed from your VIP Club.</div></c:if>
        <c:if test="${not empty param.vipError}"><div class="alert alert-error"><c:out value="${param.vipError}"/></div></c:if>

        <div class="panel" id="vipList">
            <div class="row-between" style="margin-bottom:.35rem">
                <h2>Your VIP Club list</h2>
                <div class="btns" style="margin-top:0">
                    <c:if test="${not adminView}"><button type="button" class="btn btn-primary" onclick="toggleAddVip()">&#10133; Add VIP</button>
                    <button type="button" class="btn btn-outline" onclick="toggleUpload()">&#11014; Upload Excel / CSV</button></c:if>
                    <c:if test="${not empty contacts}">
                        <a class="btn btn-outline" href="${dash}?tab=customers&${selfQs}&export=csv">&#11015; Download Excel (CSV)</a>
                    </c:if>
                </div>
            </div>
            <c:if test="${not adminView}">
            <form id="addVip" class="add-vip" method="post" action="${ctx}/review/dashboard" hidden>
                <input type="hidden" name="action" value="addContact">
                <input type="hidden" name="scanner" value="${current.id}">
                <div class="form-group"><label for="vipName">Name</label><input type="text" id="vipName" name="name" required minlength="2" maxlength="100" placeholder="e.g. Ayesha Khan"></div>
                <div class="form-group"><label for="vipPhone">WhatsApp number</label><input type="tel" id="vipPhone" name="phone" required inputmode="numeric" placeholder="10-digit mobile"></div>
                <button type="submit" class="btn btn-primary">Save</button>
                <p class="hint" style="grid-column:1/-1;margin:0">Only add customers who agreed to get offers on WhatsApp.</p>
            </form>
            <div id="vipUpload" class="vip-upload" hidden>
                <p class="hint" style="margin:0 0 .6rem">Upload many customers at once. The first row must have the column names
                    <b style="color:var(--on-surface)">Name</b> and <b style="color:var(--on-surface)">Number</b> (required),
                    <b style="color:var(--on-surface)">Gender</b> and <b style="color:var(--on-surface)">Age</b> (optional).
                    <a href="${ctx}/review/vip-upload?sample=1">&#11015; Download sample</a></p>
                <div class="row">
                    <input type="file" id="vipFile" accept=".xlsx,.xls,.csv">
                    <button type="button" class="btn btn-primary" id="vipUpBtn" onclick="uploadVip(${current.id})">Upload</button>
                </div>
                <div class="up-result" id="vipUpResult" hidden></div>
                <p class="hint" style="margin:.6rem 0 0">Numbers already in your list are kept as they are. Only add customers who agreed to get offers on WhatsApp.</p>
            </div>
            </c:if>
            <p class="hint">
                <c:choose>
                    <c:when test="${current.joinForm}">Customers who scan your QR can tap <b style="color:var(--on-surface)">&ldquo;Join our VIP Club&rdquo;</b> and leave their details. Use this list to send offers on WhatsApp.</c:when>
                    <c:otherwise>The VIP Club form is <b style="color:var(--on-surface)">switched off</b> for this sticker. Ask us to switch it on to start collecting customers.</c:otherwise>
                </c:choose>
            </p>
            <c:choose>
                <c:when test="${empty contacts}">
                    <div class="empty" style="padding:1.5rem 0 .5rem">
                        <b>&#128081;</b>
                        No members yet. Tell customers: &ldquo;Scan the QR and join our VIP Club for special offers!&rdquo;
                    </div>
                </c:when>
                <c:otherwise>
                    <c:if test="${not adminView}">
                    <div class="sel-bar">
                        <span id="selCount">0 selected</span>
                        <button type="button" class="btn btn-wa" id="nextBtn" onclick="openCompose()" disabled>Next &rsaquo;</button>
                    </div>
                    </c:if>
                    <div class="tbl-wrap">
                        <table class="contacts">
                            <thead><tr><c:if test="${not adminView}"><th class="ck"><input type="checkbox" id="selAll" aria-label="Select all" onchange="selectAll(this.checked)"></th></c:if><th>Name</th><th>Age</th><th>Gender</th><th>WhatsApp</th><th>Joined</th><c:if test="${not adminView}"><th></th></c:if></tr></thead>
                            <tbody>
                            <c:forEach var="m" items="${contacts}">
                                <tr>
                                    <c:if test="${not adminView}"><td class="ck"><input type="checkbox" class="vip-ck" data-name="<c:out value='${m.name}'/>" data-phone="${m.phone}" aria-label="Select <c:out value='${m.name}'/>" onchange="updateSel()"></td></c:if>
                                    <td><c:out value="${m.name}"/></td>
                                    <td>${empty m.age ? '—' : m.age}</td>
                                    <td><c:out value="${empty m.gender ? '—' : m.gender}"/></td>
                                    <td><c:choose>
                                        <%-- super admin never sees a client's full customer numbers --%>
                                        <c:when test="${adminView}">+91 ${fn:substring(m.phone, 0, fn:length(m.phone) - 4)}XXXX</c:when>
                                        <c:otherwise><a href="https://wa.me/91${m.phone}" target="_blank" rel="noopener">+91 ${m.phone}</a></c:otherwise>
                                    </c:choose></td>
                                    <td class="when"><fmt:formatDate value="${m.createdAt}" pattern="dd MMM, hh:mm a"/></td>
                                    <c:if test="${not adminView}"><td class="act">
                                        <button type="button" class="icon-btn" title="Edit"
                                                data-id="${m.id}" data-name="<c:out value='${m.name}'/>" data-phone="${m.phone}"
                                                data-age="${m.age}" data-gender="<c:out value='${m.gender}'/>"
                                                onclick="editVip(this)">&#9998; Edit</button>
                                        <form method="post" action="${ctx}/review/dashboard"
                                              onsubmit="return confirm('Remove ' + this.dataset.name + ' from your VIP Club?')" data-name="<c:out value='${m.name}'/>">
                                            <input type="hidden" name="action" value="deleteContact">
                                            <input type="hidden" name="scanner" value="${current.id}">
                                            <input type="hidden" name="contact" value="${m.id}">
                                            <button type="submit" class="icon-btn del" title="Delete">&#128465;</button>
                                        </form>
                                    </td></c:if>
                                </tr>
                            </c:forEach>
                            </tbody>
                        </table>
                    </div>
                </c:otherwise>
            </c:choose>
        </div>

        <c:if test="${not empty broadcasts}">
            <div class="panel" id="vipHistory">
                <h2>Offers sent</h2>
                <p class="hint">Your last ${fn:length(broadcasts)} offers. Tap <b style="color:var(--on-surface)">Open</b> to see who got it or to finish sending.</p>
                <ul class="history">
                    <c:forEach var="b" items="${broadcasts}">
                        <li class="bc" data-id="${b.id}" data-message="<c:out value='${b.message}'/>" data-link="<c:out value='${b.offerUrl}'/>">
                            <div class="who">
                                <div class="msg"><c:if test="${not empty b.imagePath}">&#128248; </c:if><c:out value="${b.message}"/></div>
                                <small><fmt:formatDate value="${b.createdAt}" pattern="dd MMM yyyy, hh:mm a"/> &middot; sent to ${b.sentCount} of ${b.total}</small>
                            </div>
                            <span class="state ${b.sentCount == b.total ? 'live' : 'paused'}">${b.sentCount}/${b.total}</span>
                            <c:if test="${not adminView}"><button type="button" class="btn btn-outline" onclick="openHistory(this.closest('.bc'))">Open</button></c:if>
                            <c:if test="${not adminView}"><c:forEach var="r" items="${b.recipients}">
                                <i hidden class="rcpt" data-name="<c:out value='${r.name}'/>" data-phone="${r.phone}" data-sent="${r.sent}"></i>
                            </c:forEach></c:if>
                        </li>
                    </c:forEach>
                </ul>
            </div>
        </c:if>

        <c:if test="${not adminView}">
        <dialog class="vip-edit" id="vipEdit">
            <form method="post" action="${ctx}/review/dashboard">
                <h2 style="margin-top:0">Edit customer</h2>
                <input type="hidden" name="action" value="editContact">
                <input type="hidden" name="scanner" value="${current.id}">
                <input type="hidden" name="contact" id="veId">
                <div class="form-group"><label for="veName">Name *</label><input type="text" id="veName" name="name" required minlength="2" maxlength="100"></div>
                <div class="form-group"><label for="vePhone">WhatsApp number *</label><input type="tel" id="vePhone" name="phone" required inputmode="numeric" placeholder="10-digit mobile"></div>
                <div class="two-col">
                    <div class="form-group"><label for="veAge">Age</label><input type="number" id="veAge" name="age" min="5" max="110"></div>
                    <div class="form-group"><label for="veGender">Gender</label>
                        <select id="veGender" name="gender"><option value="">&mdash;</option><option>Male</option><option>Female</option><option>Other</option></select></div>
                </div>
                <div class="btns">
                    <button type="submit" class="btn btn-primary">Save</button>
                    <button type="button" class="btn btn-outline" onclick="document.getElementById('vipEdit').close()">Cancel</button>
                </div>
            </form>
        </dialog>

        <%-- Step 2: write the offer --%>
        <div class="panel" id="vipCompose" hidden>
            <h2>Write your offer</h2>
            <p class="hint">Sending to <b style="color:var(--on-surface)" id="composeCount"></b>. Type <code>{name}</code> where the customer's name should go.</p>
            <textarea id="vipMsg" class="report" maxlength="1000" oninput="renderPreview()">Hi {name}! &#127881; Special offer for our VIP Club members at <c:out value="${current.businessName}"/>: </textarea>
            <div class="attach">
                <input type="file" id="offerFile" accept="image/jpeg,image/png" hidden onchange="uploadOfferImage(this)">
                <button type="button" class="btn btn-outline" id="attachBtn" onclick="document.getElementById('offerFile').click()">&#128206; Add photo</button>
                <span class="attach-note" id="attachNote">Optional. JPG or PNG, up to 5 MB.</span>
            </div>
            <div class="lbl" style="margin-top:.75rem;font-size:.72rem;color:var(--on-surface-muted)">Preview</div>
            <div class="wa-bubble" id="msgBubble">
                <div class="wa-photo" id="photoWrap" hidden>
                    <img id="photoPreview" alt="Offer photo">
                    <button type="button" class="photo-x" onclick="removeOfferImage()" aria-label="Remove photo">&#10005;</button>
                </div>
                <div id="msgPreview"></div>
                <div class="wa-link" id="linkPreview" hidden>&#128248; See the offer: <u>link added when you confirm</u></div>
            </div>
            <div class="btns">
                <button type="button" class="btn btn-outline" onclick="showStep('vipList')">&lsaquo; Back</button>
                <button type="button" class="btn btn-wa" onclick="openQueue()">Confirm</button>
            </div>
        </div>

        <%-- Step 3: send one by one from the owner's own WhatsApp --%>
        <div class="panel" id="vipQueue" hidden>
            <div class="row-between" style="margin-bottom:.35rem">
                <h2>Send on WhatsApp</h2>
                <span class="state live" id="queueProgress"></span>
            </div>
            <p class="hint">Tap <b style="color:var(--on-surface)">Send</b>. WhatsApp opens with your message ready. Press send there, come back, and tap the next one. Progress is saved, so you can finish later from &ldquo;Offers sent&rdquo;.</p>
            <ul class="queue" id="queueList"></ul>
            <div class="btns">
                <a class="btn btn-outline" href="${dash}?tab=customers&${selfQs}">Done</a>
            </div>
        </div>
        </c:if>
    </c:if>

    <%-- ═══════════════════════ ANALYTICS ═══════════════════════ --%>
    <c:if test="${tab eq 'analytics' and not empty a}">
        <div class="row-between">
            <div class="month-nav">
                <a href="${dash}?tab=analytics&${selfQs}&month=${prevMonth}" aria-label="Previous month">&#8249;</a>
                <strong><c:out value="${monthLabel}"/></strong>
                <c:choose>
                    <c:when test="${not empty nextMonth}"><a href="${dash}?tab=analytics&${selfQs}&month=${nextMonth}" aria-label="Next month">&#8250;</a></c:when>
                    <c:otherwise><span class="dis" aria-hidden="true">&#8250;</span></c:otherwise>
                </c:choose>
            </div>
            <span style="font-size:.74rem;color:var(--on-surface-muted)">Sticker <c:out value="${current.stickerNo}"/></span>
        </div>

        <div class="kpis">
            <div class="kpi">
                <div class="lbl">Customers who scanned</div>
                <div class="num">${a.totalScans}</div>
                <div class="delta">
                    <c:choose>
                        <c:when test="${empty a.changePct}">${isCurrentMonth ? 'so far this month' : 'in this month'}</c:when>
                        <c:when test="${a.changePct > 0}">&#9650; ${a.changePct}% vs last month (${a.previousMonthScans})</c:when>
                        <c:when test="${a.changePct < 0}">&#9660; ${-a.changePct}% vs last month (${a.previousMonthScans})</c:when>
                        <c:otherwise>Same as last month (${a.previousMonthScans})</c:otherwise>
                    </c:choose>
                </div>
            </div>
            <div class="kpi">
                <div class="lbl">Trips to your apps</div>
                <div class="num">${a.totalClicks}</div>
                <div class="delta">Google, Instagram &amp; more</div>
            </div>
            <div class="kpi">
                <div class="lbl">Most opened</div>
                <c:choose>
                    <c:when test="${not empty a.topApp}">
                        <c:set var="iconKey" value="${a.topApp.platform.key}"/>
                        <div class="app-name"><%@ include file="_platform-icon.jspf" %><c:out value="${a.topApp.platform.label}"/></div>
                        <div class="delta">${a.topApp.value} trips</div>
                    </c:when>
                    <c:otherwise><div class="num">—</div></c:otherwise>
                </c:choose>
            </div>
        </div>

        <c:choose>
        <c:when test="${a.totalScans == 0 and a.totalClicks == 0}">
            <div class="panel empty">
                <b>&#128247;</b>
                No scans in <c:out value="${monthLabel}"/> yet.<br>
                Keep the QR where customers can see it, like the counter or the reception desk, and ask them to scan it.
            </div>
        </c:when>
        <c:otherwise>

        <div class="panel">
            <h2>Scans per day</h2>
            <p class="hint">How many customers scanned the QR each day. Tap or hover a bar to see the number.</p>
            <div class="cols" role="img" aria-label="Scans per day in ${monthLabel}">
                <c:forEach var="b" items="${a.daily}">
                    <div class="col ${b.value == 0 ? 'zero' : ''}" tabindex="0">
                        <i style="height:${b.pct}%"></i>
                        <span class="tip"><c:out value="${b.fullLabel}"/>: ${b.value} scan${b.value == 1 ? '' : 's'}</span>
                    </div>
                </c:forEach>
            </div>
            <div class="xlabels" aria-hidden="true">
                <c:forEach var="b" items="${a.daily}" varStatus="st">
                    <span style="${st.index % 5 == 0 ? '' : 'visibility:hidden'}">${b.label}</span>
                </c:forEach>
            </div>
            <details class="tbl">
                <summary>Show as table</summary>
                <table><tr><th>Day</th><th>Scans</th></tr>
                    <c:forEach var="b" items="${a.daily}"><c:if test="${b.value > 0}"><tr><td><c:out value="${b.fullLabel}"/></td><td>${b.value}</td></tr></c:if></c:forEach>
                </table>
            </details>
        </div>

        <div class="panel">
            <h2>Where customers went</h2>
            <p class="hint">Which app customers opened from your QR. One customer can open more than one app.</p>
            <div class="apps">
                <c:forEach var="r" items="${a.apps}">
                    <c:set var="iconKey" value="${r.platform.key}"/>
                    <div class="app-row">
                        <%@ include file="_platform-icon.jspf" %>
                        <div class="nm"><c:out value="${r.platform.label}"/><c:if test="${not r.configured}"> <small>(link removed)</small></c:if></div>
                        <div class="val">${r.value}</div>
                        <div class="track"><i style="width:${r.pct}%"></i></div>
                    </div>
                </c:forEach>
            </div>
            <c:if test="${not empty current.phoneList or a.callTaps > 0}">
                <p class="hint" style="margin:.8rem 0 0">&#128222; Call buttons tapped <b style="color:var(--on-surface)">${a.callTaps}</b> time${a.callTaps == 1 ? '' : 's'} this month.</p>
            </c:if>
            <c:if test="${current.hasPay or a.payTaps > 0}">
                <p class="hint" style="margin:.8rem 0 0">&#8377; Pay now tapped <b style="color:var(--on-surface)">${a.payTaps}</b> time${a.payTaps == 1 ? '' : 's'} this month.</p>
            </c:if>
            <c:if test="${current.hasWifi or a.wifiTaps > 0}">
                <p class="hint" style="margin:.8rem 0 0">&#128246; WiFi details opened <b style="color:var(--on-surface)">${a.wifiTaps}</b> time${a.wifiTaps == 1 ? '' : 's'} this month.</p>
            </c:if>
        </div>

        <div class="two">
            <div class="panel">
                <h2>Busiest days</h2>
                <p class="hint"><c:if test="${not empty a.busiestDay}">Most scans on <b style="color:var(--on-surface)"><c:out value="${a.busiestDay}"/></b>.</c:if>&nbsp;</p>
                <div class="cols short">
                    <c:forEach var="b" items="${a.days}">
                        <div class="col ${b.value == 0 ? 'zero' : ''}" tabindex="0">
                            <i style="height:${b.pct}%"></i>
                            <span class="tip"><c:out value="${b.fullLabel}"/>: ${b.value}</span>
                        </div>
                    </c:forEach>
                </div>
                <div class="xlabels short" aria-hidden="true"><c:forEach var="b" items="${a.days}"><span>${b.label}</span></c:forEach></div>
            </div>
            <div class="panel">
                <h2>Busiest time</h2>
                <p class="hint"><c:if test="${not empty a.busiestTime}">Most scans between <b style="color:var(--on-surface)"><c:out value="${a.busiestTime}"/></b>.</c:if>&nbsp;</p>
                <div class="cols short">
                    <c:forEach var="b" items="${a.hours}">
                        <div class="col ${b.value == 0 ? 'zero' : ''}" tabindex="0">
                            <i style="height:${b.pct}%"></i>
                            <span class="tip"><c:out value="${b.fullLabel}"/>: ${b.value}</span>
                        </div>
                    </c:forEach>
                </div>
                <div class="xlabels short" aria-hidden="true">
                    <c:forEach var="b" items="${a.hours}" varStatus="st"><span style="${st.index % 3 == 0 ? '' : 'visibility:hidden'}">${b.label}</span></c:forEach>
                </div>
            </div>
        </div>

        </c:otherwise>
        </c:choose>

        <div class="panel">
            <h2>&#128221; Monthly report</h2>
            <p class="hint">A short summary you can save or send on WhatsApp. These are QR scans, not reviews. Google doesn't tell anyone who actually posted a review.</p>
            <textarea class="report" id="reportText" readonly><c:out value="${reportText}"/></textarea>
            <div class="btns">
                <a class="btn btn-wa" href="<c:out value="${reportWa}"/>" target="_blank" rel="noopener">Share on WhatsApp</a>
                <button type="button" class="btn btn-outline" id="copyBtn" onclick="copyReport()">Copy</button>
            </div>
        </div>
    </c:if>

    <%-- ═══════════════════════ STAMP CARD / SCRATCH CARD tabs ═══════════════════════ --%>
    <c:if test="${tab eq 'stamp' or tab eq 'scratch'}">
        <c:if test="${not empty param.rwOk}"><div class="alert alert-success"><c:out value="${param.rwOk}"/></div></c:if>
        <c:if test="${not empty param.rwError}"><div class="alert alert-error"><c:out value="${param.rwError}"/></div></c:if>

        <c:if test="${tab eq 'scratch' and current.scratchAllowed and not adminView}">
            <div class="panel">
                <h2>&#127915; Claim a scratch code</h2>
                <p class="hint">Customer shows a code at the counter? Type it here. It works only once.</p>
                <form method="post" action="${ctx}/review/dashboard" class="rw-inline">
                    <input type="hidden" name="action" value="rwRedeemCode">
                    <input type="hidden" name="scanner" value="${current.id}">
                    <input type="text" name="code" maxlength="8" required placeholder="e.g. K7P2QX" autocomplete="off" style="text-transform:uppercase;letter-spacing:.12em;font-weight:700">
                    <button type="submit" class="btn btn-primary">Check &amp; claim</button>
                </form>
            </div>
        </c:if>

        <c:if test="${tab eq 'stamp' and current.stampAllowed and not adminView}">
            <div class="panel">
                <h2>&#127915; Claim a stamp card reward</h2>
                <p class="hint">When a customer's card is full, their phone shows a 6-letter code. Type it here, then give the reward. Their card starts again from 0.</p>
                <form method="post" action="${ctx}/review/dashboard" class="rw-inline">
                    <input type="hidden" name="action" value="rwRedeemStampCode">
                    <input type="hidden" name="scanner" value="${current.id}">
                    <input type="text" name="code" maxlength="8" required placeholder="e.g. K7P2QX" autocomplete="off" style="text-transform:uppercase;letter-spacing:.12em;font-weight:700">
                    <button type="submit" class="btn btn-primary">Check &amp; give reward</button>
                </form>
            </div>
        </c:if>

        <%-- ── Stamp card ── --%>
        <c:if test="${tab eq 'stamp' and current.stampAllowed}">
            <div class="panel" id="stampPanel">
                <div class="row-between" style="margin-bottom:.35rem">
                    <h2>&#11088; Stamp card</h2>
                    <span class="state ${not empty program and program.active ? 'live' : 'paused'}">${not empty program and program.active ? 'LIVE' : 'OFF'}</span>
                </div>
                <p class="hint">Customers get one stamp a day when they scan. When the card is full they get a code; enter it above (or tap <b style="color:var(--on-surface)">Give reward</b> below) and give the reward.</p>
                <div class="kpis">
                    <div class="kpi"><div class="lbl">Stamps today</div><div class="num">${stampsToday}</div></div>
                    <div class="kpi"><div class="lbl">Customers collecting</div><div class="num">${fn:length(cards)}</div></div>
                    <div class="kpi"><div class="lbl">Rewards given</div><div class="num">${rewardsGiven}</div></div>
                </div>
                <c:if test="${not adminView}">
                    <form method="post" action="${ctx}/review/dashboard" class="rw-grid">
                        <input type="hidden" name="action" value="rwSaveStamp">
                        <input type="hidden" name="scanner" value="${current.id}">
                        <div class="form-group"><label for="rwNeeded">Stamps to collect</label>
                            <input type="number" id="rwNeeded" name="stampsNeeded" min="2" max="50" required value="${empty program ? 10 : program.stampsNeeded}"></div>
                        <div class="form-group"><label for="rwReward">Reward</label>
                            <input type="text" id="rwReward" name="reward" maxlength="150" required placeholder="e.g. Free scoop of ice cream" value="<c:out value='${program.reward}'/>"></div>
                        <label class="rw-check"><input type="checkbox" name="active" ${empty program or program.active ? 'checked' : ''}> Show the stamp card to customers</label>
                        <button type="submit" class="btn btn-primary">Save stamp card</button>
                    </form>
                </c:if>
                <c:if test="${adminView and not empty program}">
                    <p class="hint"><b style="color:var(--on-surface)">${program.stampsNeeded} stamps</b> = <c:out value="${program.reward}"/></p>
                </c:if>

                <c:if test="${not empty cards}">
                    <div class="tbl-wrap">
                        <table class="contacts">
                            <thead><tr><th>Customer</th><th>WhatsApp</th><th>Stamps</th><th>Last stamp</th><th></th></tr></thead>
                            <tbody>
                            <c:forEach var="cd" items="${cards}">
                                <tr>
                                    <td><c:out value="${empty cd.name ? '—' : cd.name}"/></td>
                                    <td>+91 ${adminView ? fn:substring(cd.phone, 0, 6).concat('XXXX') : cd.phone}</td>
                                    <td title="<c:forEach var='d' items='${cd.dates}' varStatus='ds'><fmt:formatDate value='${d}' pattern='dd MMM'/>${ds.last ? '' : ', '}</c:forEach>">
                                        <b>${cd.count}</b> / ${cd.needed}<c:if test="${cd.complete}"> &#127881;<c:if test="${not empty cd.code and not adminView}"> <code>${cd.code}</code></c:if></c:if>
                                    </td>
                                    <td class="when"><fmt:formatDate value="${cd.dates[cd.count - 1]}" pattern="dd MMM"/></td>
                                    <td>
                                        <c:if test="${cd.complete and not adminView}">
                                            <form method="post" action="${ctx}/review/dashboard" style="margin:0"
                                                  onsubmit="return confirm('Give the reward to <c:out value="${empty cd.name ? cd.phone : cd.name}"/>? Their card starts again from 0.')">
                                                <input type="hidden" name="action" value="rwRedeemStamp">
                                                <input type="hidden" name="scanner" value="${current.id}">
                                                <input type="hidden" name="phone" value="${cd.phone}">
                                                <button type="submit" class="btn btn-wa" style="padding:.35rem .7rem;font-size:.78rem">Give reward</button>
                                            </form>
                                        </c:if>
                                    </td>
                                </tr>
                            </c:forEach>
                            </tbody>
                        </table>
                    </div>
                    <p class="hint">Hover or long-press the stamp count to see the dates. Check them if something looks odd.</p>
                </c:if>

                <c:if test="${not empty given}">
                    <h2 style="margin-top:1.2rem">Rewards given</h2>
                    <div class="tbl-wrap">
                        <table class="contacts">
                            <thead><tr><th>When</th><th>Customer</th><th>Reward</th><th>Code</th></tr></thead>
                            <tbody>
                            <c:forEach var="gv" items="${given}">
                                <tr>
                                    <td class="when"><fmt:formatDate value="${gv.givenAt}" pattern="dd MMM, hh:mm a"/></td>
                                    <td><c:out value="${empty gv.name ? '—' : gv.name}"/><br><small style="color:var(--on-surface-muted)">+91 ${adminView ? fn:substring(gv.phone, 0, 6).concat('XXXX') : gv.phone}</small></td>
                                    <td><b><c:out value="${empty program ? '' : program.reward}"/></b><br><small style="color:var(--on-surface-muted)">${gv.stamps} stamps</small></td>
                                    <td><c:choose><c:when test="${not empty gv.code}"><code>${gv.code}</code> <span class="state live">CLAIMED</span></c:when><c:otherwise><span class="state live">GIVEN</span></c:otherwise></c:choose></td>
                                </tr>
                            </c:forEach>
                            </tbody>
                        </table>
                    </div>
                </c:if>
            </div>
        </c:if>

        <%-- ── Scratch card ── --%>
        <c:if test="${tab eq 'scratch' and current.scratchAllowed}">
            <div class="panel" id="scratchPanel">
                <div class="row-between" style="margin-bottom:.35rem">
                    <h2>&#127873; Scratch card</h2>
                    <span class="state ${not empty campaign and not campaign.ended ? 'live' : 'paused'}">${empty campaign ? 'OFF' : campaign.ended ? 'ENDED' : 'LIVE'}</span>
                </div>
                <c:choose>
                    <c:when test="${not empty campaign}">
                        <div class="kpis">
                            <c:choose>
                                <c:when test="${campaign.amountMode and campaign.hasPercent}">
                                    <div class="kpi"><div class="lbl">Prizes left</div><div class="num">${campaign.prizesLeft}</div><div class="delta">of ${campaign.prizesTotal}</div></div>
                                </c:when>
                                <c:when test="${campaign.amountMode}">
                                    <div class="kpi"><div class="lbl">Budget left</div><div class="num">&#8377;${campaign.budgetLeft}</div><div class="delta">of &#8377;${campaign.budgetTotal}</div></div>
                                </c:when>
                                <c:otherwise>
                                    <div class="kpi"><div class="lbl">Offers</div><div class="num">${fn:length(campaign.offers)}</div><div class="delta">one shown at random</div></div>
                                </c:otherwise>
                            </c:choose>
                            <div class="kpi"><div class="lbl">Scratches today</div><div class="num">${scratchesToday}</div></div>
                            <div class="kpi"><div class="lbl">Wins today</div><div class="num">${winsToday}</div></div>
                        </div>
                        <c:if test="${campaign.ended}">
                            <div class="alert alert-error">This scratch card ended on <fmt:formatDate value="${campaign.endsAt}" pattern="dd MMM, hh:mm a"/>, so customers no longer see it. Winners can still claim their codes below. Start a new scratch card to run it again.</div>
                        </c:if>
                        <c:if test="${campaign.usedUp and not campaign.ended}">
                            <div class="alert alert-error">All prizes are used up, so every customer now sees &ldquo;Better luck next time&rdquo;. Start a new scratch card below to give more prizes.</div>
                        </c:if>
                        <c:choose>
                            <c:when test="${campaign.amountMode}">
                                <div class="tbl-wrap">
                                    <table class="contacts">
                                        <thead><tr><th>Prize</th><th>Min bill</th><th>Left</th></tr></thead>
                                        <tbody>
                                        <c:forEach var="sl" items="${campaign.slabs}">
                                            <tr><td><b><c:out value="${sl.prizeText}"/></b></td><td><c:choose><c:when test="${sl.minBill == 0}">Any</c:when><c:otherwise>&#8377;${sl.minBill}</c:otherwise></c:choose></td><td>${sl.remaining} of ${sl.totalCount}</td></tr>
                                        </c:forEach>
                                        </tbody>
                                    </table>
                                </div>
                                <p class="hint"><c:choose><c:when test="${not empty campaign.outOf}">Prizes are spread at random over <b style="color:var(--on-surface)">${campaign.outOf} customers</b><c:if test="${campaign.lowestMinBill > 0}"> with a bill of &#8377;${campaign.lowestMinBill} or more</c:if> (${campaign.eligiblePlayed} have scratched so far).</c:when><c:otherwise>Winning chance: <b style="color:var(--on-surface)">${campaign.winPercent}%</b> per scratch.</c:otherwise></c:choose> Started <fmt:formatDate value="${campaign.createdAt}" pattern="dd MMM, hh:mm a"/>.<c:if test="${not empty campaign.endsAt and not campaign.ended}"> Ends <b style="color:var(--on-surface)"><fmt:formatDate value="${campaign.endsAt}" pattern="dd MMM, hh:mm a"/></b>.</c:if></p>
                            </c:when>
                            <c:otherwise>
                                <ul class="rw-offers"><c:forEach var="o" items="${campaign.offers}"><li><c:out value="${o}"/></li></c:forEach></ul>
                                <p class="hint">Every scratch shows one of these. Started <fmt:formatDate value="${campaign.createdAt}" pattern="dd MMM, hh:mm a"/>.<c:if test="${not empty campaign.endsAt and not campaign.ended}"> Ends <b style="color:var(--on-surface)"><fmt:formatDate value="${campaign.endsAt}" pattern="dd MMM, hh:mm a"/></b>.</c:if></p>
                            </c:otherwise>
                        </c:choose>
                        <c:if test="${not adminView}">
                            <form method="post" action="${ctx}/review/dashboard" style="margin-top:.5rem"
                                  onsubmit="return confirm('Stop the scratch card? Customers will not see it until you start a new one.')">
                                <input type="hidden" name="action" value="rwStopScratch">
                                <input type="hidden" name="scanner" value="${current.id}">
                                <button type="submit" class="btn btn-outline">Stop scratch card</button>
                            </form>
                        </c:if>
                    </c:when>
                    <c:otherwise>
                        <p class="hint">No scratch card running. Start one below.</p>
                    </c:otherwise>
                </c:choose>

                <c:if test="${not adminView}">
                    <details class="rw-new" ${empty campaign or campaign.usedUp or campaign.ended ? 'open' : ''}>
                        <summary>${empty campaign ? 'Start a scratch card' : 'Start a new scratch card (replaces the current one)'}</summary>
                        <form method="post" action="${ctx}/review/dashboard" id="scratchForm">
                            <input type="hidden" name="action" value="rwStartScratch">
                            <input type="hidden" name="scanner" value="${current.id}">
                            <div class="rw-modes">
                                <label><input type="radio" name="mode" value="AMOUNT" checked onchange="rwMode()"> <span>&#8377; Money off</span></label>
                                <label><input type="radio" name="mode" value="OFFER" onchange="rwMode()"> <span>&#127991; Offers</span></label>
                            </div>
                            <div id="rwAmount">
                                <p class="hint">Set your prizes: rupees off (e.g. &#8377;50 off) or a percent off the bill (e.g. 10% off). Customers type their bill amount, and only prizes whose minimum bill they reach can come up. When all prizes are won, everyone sees &ldquo;Better luck next time&rdquo;.</p>
                                <div id="slabRows">
                                    <div class="rw-slab">
                                        <label>Prize type<select name="slabUnit"><option value="RS">&#8377; off</option><option value="PCT">% off bill</option></select></label>
                                        <label>Value<input type="number" name="slabAmount" min="1" placeholder="10"></label>
                                        <label>How many<input type="number" name="slabCount" min="1" placeholder="20"></label>
                                        <label>Min bill &#8377;<input type="number" name="slabMin" min="0" placeholder="100"></label>
                                    </div>
                                </div>
                                <button type="button" class="btn btn-outline" onclick="rwAddSlab()">&#10133; Add prize</button>
                                <p class="hint" id="rwBudget"></p>
                                <div class="form-group" style="max-width:260px;margin-top:.6rem"><label for="rwOutOf">Out of how many customers?</label>
                                    <input type="number" id="rwOutOf" name="outOf" min="1" placeholder="100">
                                    <small class="hint" id="rwOutHint">The prizes are mixed at random among this many customers (who reach the minimum bill); the others see &ldquo;Better luck next time&rdquo;.</small></div>
                                <details style="margin-top:.4rem"><summary class="hint" style="cursor:pointer;margin:0">Or use a fixed winning chance</summary>
                                <div class="form-group" style="max-width:220px;margin-top:.4rem"><label for="rwWin">Winning chance % (used only when the box above is empty)</label>
                                    <input type="number" id="rwWin" name="winPercent" min="1" max="100" placeholder="40"></div></details>
                            </div>
                            <div id="rwOffer" hidden>
                                <p class="hint">Every scratch shows one of these, picked at random.</p>
                                <div id="offerRows">
                                    <textarea name="offer" maxlength="200" rows="2" placeholder="e.g. Free chocolate topping on any sundae"></textarea>
                                </div>
                                <button type="button" class="btn btn-outline" onclick="rwAddOffer()">&#10133; Add offer</button>
                            </div>
                            <div class="form-group" style="max-width:360px;margin-top:.8rem"><label for="rwEndDay">Stop automatically</label>
                                <div class="rw-ends">
                                    <select id="rwEndDay" aria-label="Stop on which day"></select>
                                    <select id="rwEndTime" aria-label="Stop at what time" disabled></select>
                                </div>
                                <input type="hidden" name="endsAt" id="rwEnds">
                                <small class="hint" id="rwEndHint">For a one-day offer, pick Today and your closing time.</small></div>
                            <button type="submit" class="btn btn-primary" style="margin-top:1rem">Start scratch card</button>
                        </form>
                    </details>
                </c:if>

                <c:if test="${not empty plays}">
                    <h2 style="margin-top:1.2rem">Latest scratches</h2>
                    <div class="tbl-wrap">
                        <table class="contacts">
                            <thead><tr><th>When</th><th>Customer</th><c:if test="${campaign.amountMode}"><th>Bill</th></c:if><th>Result</th><th>Code</th></tr></thead>
                            <tbody>
                            <c:forEach var="pl" items="${plays}">
                                <tr>
                                    <td class="when"><fmt:formatDate value="${pl.createdAt}" pattern="dd MMM, hh:mm a"/></td>
                                    <td><c:out value="${empty pl.name ? '—' : pl.name}"/><br><small style="color:var(--on-surface-muted)">+91 ${adminView ? fn:substring(pl.phone, 0, 6).concat('XXXX') : pl.phone}</small></td>
                                    <c:if test="${campaign.amountMode}"><td><c:choose><c:when test="${empty pl.billAmount}">—</c:when><c:otherwise>&#8377;${pl.billAmount}</c:otherwise></c:choose></td></c:if>
                                    <td><c:choose><c:when test="${pl.won}"><b><c:out value="${pl.prizeText}"/></b></c:when><c:otherwise><span style="color:var(--on-surface-muted)">No win</span></c:otherwise></c:choose></td>
                                    <td><c:if test="${pl.won}"><code>${pl.code}</code> <span class="state ${empty pl.redeemedAt ? 'paused' : 'live'}">${empty pl.redeemedAt ? 'NOT CLAIMED' : 'CLAIMED'}</span></c:if></td>
                                </tr>
                            </c:forEach>
                            </tbody>
                        </table>
                    </div>
                </c:if>
            </div>
        </c:if>
    </c:if>

    <%-- ═══════════════════════ LINKS ═══════════════════════ --%>
    <c:if test="${tab eq 'links'}">
        <c:if test="${param.saved eq '1'}"><div class="alert alert-success">Links saved. Your QR uses them right away, no new sticker needed.</div></c:if>
        <c:if test="${not empty param.error}"><div class="alert alert-error"><c:out value="${param.error}"/></div></c:if>

        <div class="panel">
            <div class="row-between" style="margin-bottom:.35rem">
                <h2>Where your QR sends customers</h2>
                <span class="state ${current.active ? 'live' : 'paused'}">${current.active ? 'LIVE' : 'PAUSED'}</span>
            </div>
            <p class="hint">Add the links you want. Leave a box empty to hide that app.</p>

            <div class="flow">
                <span style="font-size:1.3rem" aria-hidden="true">&#128073;</span>
                <span>
                    <c:choose>
                        <c:when test="${current.linkCount == 1 and not current.joinForm and not current.hasWifi and not current.hasPay}">Customers go <b>straight to <c:forEach var="e" items="${current.links}"><c:out value="${e.key.label}"/></c:forEach></b> when they scan.</c:when>
                        <c:when test="${current.linkCount == 0 and not current.hasWifi and not current.hasPay}">Customers see just the <b>&ldquo;Join our VIP Club&rdquo;</b> form. Add your links below to show those buttons too.</c:when>
                        <c:otherwise>Customers see a page with <b>${current.linkCount} button${current.linkCount == 1 ? '' : 's'}</b><c:if test="${current.joinForm}"> and the VIP Club form</c:if>.</c:otherwise>
                    </c:choose>
                    <a href="<c:out value="${previewUrl}"/>" target="_blank" rel="noopener" style="white-space:nowrap">Preview &#8599;</a>
                </span>
            </div>

            <form method="post" action="${ctx}/review/dashboard">
                <fieldset ${adminView ? 'disabled' : ''} style="border:0;margin:0;padding:0;min-width:0">
                <input type="hidden" name="action" value="saveLinks">
                <input type="hidden" name="scanner" value="${current.id}">
                <c:forEach var="p" items="${platforms}">
                    <c:set var="iconKey" value="${p.key}"/>
                    <div class="link-field">
                        <div class="ic"><%@ include file="_platform-icon.jspf" %></div>
                        <label for="f-${p.key}"><c:out value="${p.label}"/><c:if test="${p.key eq 'google'}"> review link</c:if></label>
                        <input type="${p.key eq 'instagram' ? 'text' : p.key eq 'chat' ? 'tel' : 'url'}" id="f-${p.key}" name="${p.key}" maxlength="500"
                               value="<c:out value="${current.linksByKey[p.key]}"/>"
                               placeholder="<c:out value="${p.placeholder}"/>">
                        <div class="fh">
                            <c:choose>
                                <c:when test="${p.key eq 'google'}">Google Business Profile &rarr; <b>Ask for reviews</b> &rarr; copy link. It opens the "write a review" box directly.</c:when>
                                <c:when test="${p.key eq 'instagram'}">Your Instagram username or profile link.</c:when>
                                <c:when test="${p.key eq 'facebook'}">Your Facebook page link.</c:when>
                                <c:when test="${p.key eq 'whatsapp'}">WhatsApp &rarr; Updates &rarr; your channel &rarr; <b>Share</b> &rarr; copy link.</c:when>
                                <c:when test="${p.key eq 'youtube'}">Your YouTube channel link.</c:when>
                                <c:when test="${p.key eq 'swiggy'}">Open your restaurant on Swiggy &rarr; <b>Share</b> &rarr; copy link.</c:when>
                                <c:when test="${p.key eq 'zomato'}">Open your restaurant on Zomato &rarr; <b>Share</b> &rarr; copy link.</c:when>
                                <c:when test="${p.key eq 'ownly'}">Your restaurant's link on Ownly (Rapido app &rarr; Share).</c:when>
                                <c:otherwise>Your shop's WhatsApp number. Customers tap it to chat with you.</c:otherwise>
                            </c:choose>
                        </div>
                    </div>
                </c:forEach>
                <c:set var="iconKey" value="wifi"/>
                <div class="link-field">
                    <div class="ic"><%@ include file="_platform-icon.jspf" %></div>
                    <label for="f-wifi">Free WiFi for customers</label>
                    <div style="display:flex;gap:.5rem;flex-wrap:wrap">
                        <input type="text" id="f-wifi" name="wifiName" maxlength="32" style="flex:1;min-width:150px"
                               value="<c:out value="${current.wifiName}"/>" placeholder="WiFi name">
                        <input type="text" name="wifiPassword" maxlength="63" style="flex:1;min-width:150px" autocomplete="off"
                               value="<c:out value="${current.wifiPassword}"/>" placeholder="Password (empty = no password)">
                    </div>
                    <div class="fh">Customers see the name and password with a Copy button. Use your <b>guest</b> WiFi. Leave the name empty to hide the WiFi button.</div>
                </div>
                <c:set var="iconKey" value="pay"/>
                <div class="link-field">
                    <div class="ic"><%@ include file="_platform-icon.jspf" %></div>
                    <label for="f-upi">UPI ID for the &ldquo;Pay now&rdquo; button</label>
                    <input type="text" id="f-upi" name="upiId" maxlength="64" autocomplete="off"
                           value="<c:out value="${current.upiId}"/>" placeholder="e.g. yourshop@okicici">
                    <div class="fh">Customers tap <b>Pay now</b> to open GPay, PhonePe or Paytm with your UPI ID. Money comes straight to you; check your bank app or soundbox to confirm. Shown at the very top of your scan page. Leave it empty to hide the button.</div>
                </div>

                <h2 style="margin-top:1.4rem">Call numbers</h2>
                <p class="hint">Shown as tap-to-call buttons at the top of your scan page. Mobile or landline with STD code, up to 5.</p>
                <div id="ownerPhones">
                    <c:forEach var="ph" items="${current.phoneList}">
                        <div style="display:flex;gap:.4rem;margin-bottom:.4rem">
                            <input type="tel" name="callPhone" maxlength="16" inputmode="tel" value="${ph}" style="flex:1">
                            <button type="button" class="btn btn-outline" title="Remove" onclick="this.parentNode.remove()">&#10005;</button>
                        </div>
                    </c:forEach>
                </div>
                <c:if test="${not adminView}"><button type="button" class="btn btn-outline" onclick="addOwnerPhone()">&#10133; Add number</button></c:if>

                <h2 style="margin-top:1.4rem">Button order</h2>
                <p class="hint">Use &uarr; &darr; to choose what customers see first on your scan page. Faded ones are not set up, so they don't show.</p>
                <input type="hidden" name="linkOrder" id="linkOrder" value="${current.linkOrderKeys}">
                <ol class="ord-list" id="ordList">
                    <c:forEach var="k" items="${fn:split(current.linkOrderKeys, ',')}">
                        <c:choose>
                            <c:when test="${k eq 'vip'}">
                                <li data-key="vip" class="${current.joinForm or current.rewardsAllowed ? '' : 'off'}"><span class="n"></span><span class="em">&#128081;</span>VIP Club / Rewards <span class="ord-move"><button type="button" onclick="moveOrd(this,-1)" aria-label="Move up">&uarr;</button><button type="button" onclick="moveOrd(this,1)" aria-label="Move down">&darr;</button></span></li>
                            </c:when>
                            <c:when test="${k eq 'wifi'}">
                                <c:set var="iconKey" value="wifi"/>
                                <li data-key="wifi" class="${current.hasWifi ? '' : 'off'}"><span class="n"></span><%@ include file="_platform-icon.jspf" %>Free WiFi <span class="ord-move"><button type="button" onclick="moveOrd(this,-1)" aria-label="Move up">&uarr;</button><button type="button" onclick="moveOrd(this,1)" aria-label="Move down">&darr;</button></span></li>
                            </c:when>
                            <c:when test="${k eq 'pay'}"></c:when><%-- Pay now always shows at the top --%>
                            <c:otherwise>
                                <c:set var="iconKey" value="${k}"/>
                                <li data-key="${k}" class="${empty current.linksByKey[k] ? 'off' : ''}"><span class="n"></span><%@ include file="_platform-icon.jspf" %><c:out value="${current.platformsByKey[k].label}"/> <span class="ord-move"><button type="button" onclick="moveOrd(this,-1)" aria-label="Move up">&uarr;</button><button type="button" onclick="moveOrd(this,1)" aria-label="Move down">&darr;</button></span></li>
                            </c:otherwise>
                        </c:choose>
                    </c:forEach>
                </ol>
                <c:if test="${not adminView}"><button type="submit" class="btn btn-primary">Save links</button></c:if>
                </fieldset>
            </form>
        </div>

        <c:if test="${not adminView}">
        <div class="panel" id="password">
            <h2>Change password</h2>
            <p class="hint">You log in with <b style="color:var(--on-surface)">+91 <c:out value="${sessionScope.reviewOwnerPhone}"/></b>.</p>
            <c:if test="${param.pwSaved eq '1'}"><div class="alert alert-success">Password changed.</div></c:if>
            <c:if test="${not empty param.pwError}"><div class="alert alert-error"><c:out value="${param.pwError}"/></div></c:if>
            <form method="post" action="${ctx}/review/dashboard#password" style="max-width:360px">
                <input type="hidden" name="action" value="changePassword">
                <input type="hidden" name="scanner" value="${current.id}">
                <div class="form-group"><label for="cp">Current password</label><input type="password" id="cp" name="currentPassword" required autocomplete="current-password"></div>
                <div class="form-group"><label for="np">New password</label><input type="password" id="np" name="newPassword" required minlength="6" autocomplete="new-password"></div>
                <div class="form-group"><label for="np2">New password again</label><input type="password" id="np2" name="confirmPassword" required minlength="6" autocomplete="new-password"></div>
                <button type="submit" class="btn btn-outline">Change password</button>
            </form>
        </div>
        </c:if>
    </c:if>

    </c:otherwise>
    </c:choose>
</div>

<script>
/* Button order on the scan page (Links tab): rows move in the list, the order goes in #linkOrder */
function addOwnerPhone() {
    var box = document.getElementById('ownerPhones');
    if (box.children.length >= 5) return;
    var row = document.createElement('div');
    row.style.cssText = 'display:flex;gap:.4rem;margin-bottom:.4rem';
    row.innerHTML = '<input type="tel" name="callPhone" maxlength="16" inputmode="tel" placeholder="e.g. 98765 43210" style="flex:1">'
        + '<button type="button" class="btn btn-outline" title="Remove" onclick="this.parentNode.remove()">&#10005;</button>';
    box.appendChild(row);
    row.querySelector('input').focus();
}

function moveOrd(btn, dir) {
    var li = btn.closest('li'), list = li.parentNode;
    if (dir < 0 && li.previousElementSibling) list.insertBefore(li, li.previousElementSibling);
    if (dir > 0 && li.nextElementSibling) list.insertBefore(li.nextElementSibling, li);
    numberOrd();
}
function numberOrd() {
    var list = document.getElementById('ordList');
    if (!list) return;
    var rows = list.querySelectorAll('li'), keys = [];
    rows.forEach(function (li, i) {
        li.querySelector('.n').textContent = i + 1;
        var b = li.querySelectorAll('.ord-move button');
        b[0].disabled = i === 0;
        b[1].disabled = i === rows.length - 1;
        keys.push(li.dataset.key);
    });
    document.getElementById('linkOrder').value = keys.join(',');
}
document.addEventListener('DOMContentLoaded', numberOrd);
function copyReport() {
    var box = document.getElementById('reportText');
    var done = function () { document.getElementById('copyBtn').textContent = 'Copied ✓'; };
    if (navigator.clipboard && window.isSecureContext) {
        navigator.clipboard.writeText(box.value).then(done);
    } else {
        box.select(); document.execCommand('copy'); done();
    }
}

/* ── VIP Club: pick customers → write offer → send one by one from the owner's WhatsApp ── */
var picked = [];

function toggleAddVip() {
    var f = document.getElementById('addVip');
    f.hidden = !f.hidden;
    if (!f.hidden) document.getElementById('vipName').focus();
}

function toggleUpload() {
    var u = document.getElementById('vipUpload');
    u.hidden = !u.hidden;
}

function esc(t) { var d = document.createElement('div'); d.textContent = t; return d.innerHTML; }

/* Bulk upload: good rows are saved, bad rows are listed with their row number */
function uploadVip(scannerId) {
    var f = document.getElementById('vipFile').files[0], out = document.getElementById('vipUpResult'),
        btn = document.getElementById('vipUpBtn');
    out.hidden = false;
    if (!f) { out.innerHTML = '<div class="alert alert-error">Please choose a file.</div>'; return; }
    var fd = new FormData();
    fd.append('scanner', scannerId);
    fd.append('file', f);
    btn.disabled = true; btn.textContent = 'Uploading...';
    fetch('${ctx}/review/vip-upload', { method: 'POST', body: fd, credentials: 'same-origin' })
        .then(function (r) { return r.json(); })
        .then(function (r) {
            if (r.error) { out.innerHTML = '<div class="alert alert-error">' + esc(r.error) + '</div>'; return; }
            var html = '<div class="alert ' + (r.added > 0 ? 'alert-success' : 'alert-error') + '">'
                + '<b>' + r.added + '</b> new customer' + (r.added === 1 ? '' : 's') + ' added'
                + (r.existing ? ', ' + r.existing + ' already in your list' : '')
                + (r.errors.length ? ', <b>' + r.errors.length + '</b> row' + (r.errors.length === 1 ? '' : 's') + ' skipped' : '') + '.</div>';
            if (r.errors.length) {
                html += 'Fix these rows and upload the file again (rows already added are not added twice):<ul>'
                    + r.errors.map(function (e) { return '<li>Row ' + e.row + ': ' + esc(e.msg) + '</li>'; }).join('') + '</ul>';
            }
            if (r.added > 0) html += '<button type="button" class="btn btn-outline" style="margin-top:.6rem" onclick="location.reload()">Show updated list</button>';
            out.innerHTML = html;
        })
        .catch(function () { out.innerHTML = '<div class="alert alert-error">Upload failed. Check your internet and try again.</div>'; })
        .then(function () { btn.disabled = false; btn.textContent = 'Upload'; });
}

function editVip(b) {
    document.getElementById('veId').value = b.dataset.id;
    document.getElementById('veName').value = b.dataset.name;
    document.getElementById('vePhone').value = b.dataset.phone;
    document.getElementById('veAge').value = b.dataset.age || '';
    document.getElementById('veGender').value = b.dataset.gender || '';
    document.getElementById('vipEdit').showModal();
}

function boxes() { return Array.prototype.slice.call(document.querySelectorAll('.vip-ck')); }

function selectAll(on) { boxes().forEach(function (b) { b.checked = on; }); updateSel(); }

function updateSel() {
    var all = boxes(), n = all.filter(function (b) { return b.checked; }).length;
    document.getElementById('selCount').textContent = n + ' selected';
    document.getElementById('nextBtn').disabled = n === 0;
    var sa = document.getElementById('selAll');
    sa.checked = n > 0 && n === all.length;
    sa.indeterminate = n > 0 && n < all.length;
}

function showStep(id) {
    ['vipList', 'vipHistory', 'vipCompose', 'vipQueue'].forEach(function (s) {
        var el = document.getElementById(s);
        if (el) el.hidden = s === 'vipHistory' ? id !== 'vipList' : s !== id;
    });
    window.scrollTo({ top: 0, behavior: 'smooth' });
}

function openCompose() {
    picked = boxes().filter(function (b) { return b.checked; })
                    .map(function (b) { return { name: b.dataset.name, phone: b.dataset.phone }; });
    if (!picked.length) return;
    document.getElementById('composeCount').textContent =
        picked.length + (picked.length === 1 ? ' customer' : ' customers');
    renderPreview();
    showStep('vipCompose');
}

/* "{name}" becomes the customer's first name, e.g. "Ayesha Khan" → "Ayesha" */
function personalise(msg, name) {
    var first = (name || '').trim().split(/\s+/)[0] || '';
    return msg.replace(/\{name\}/gi, first);
}

function renderPreview() {
    var msg = document.getElementById('vipMsg').value;
    document.getElementById('msgPreview').textContent = personalise(msg, picked.length ? picked[0].name : 'Ayesha');
}

var dashUrl = '${ctx}/review/dashboard', scannerId = '${current.id}';

/* ── Rewards tab: scratch card form ── */
function rwMode() {
    var form = document.getElementById('scratchForm');
    if (!form) return;
    var offer = form.querySelector('input[name=mode]:checked').value === 'OFFER';
    document.getElementById('rwAmount').hidden = offer;
    document.getElementById('rwOffer').hidden = !offer;
}
function rwAddSlab() {
    var rows = document.getElementById('slabRows');
    if (rows.children.length >= 10) return;
    var row = rows.children[0].cloneNode(true);
    row.querySelectorAll('input').forEach(function (i) { i.value = ''; });
    row.querySelector('select').selectedIndex = 0;
    rows.appendChild(row);
}
/* "Stop automatically": day + time dropdowns fill the hidden endsAt (yyyy-MM-ddTHH:mm, the shop's local time). */
(function () {
    var day = document.getElementById('rwEndDay'), time = document.getElementById('rwEndTime');
    if (!day) return;
    var hidden = document.getElementById('rwEnds'), hint = document.getElementById('rwEndHint');
    var MON = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    var DOW = ['Sun','Mon','Tue','Wed','Thu','Fri','Sat'];
    function pad(n) { return (n < 10 ? '0' : '') + n; }
    function ymd(d) { return d.getFullYear() + '-' + pad(d.getMonth() + 1) + '-' + pad(d.getDate()); }
    function label12(h, m) { return ((h % 12) || 12) + ':' + pad(m) + (h < 12 ? ' AM' : ' PM'); }
    day.add(new Option("Don't stop automatically", ''));
    for (var i = 0; i < 8; i++) {
        var d = new Date(); d.setDate(d.getDate() + i);
        var name = i === 0 ? 'Today' : i === 1 ? 'Tomorrow' : DOW[d.getDay()];
        day.add(new Option(name + ', ' + d.getDate() + ' ' + MON[d.getMonth()], ymd(d)));
    }
    for (var h = 0; h < 24; h++) for (var m = 0; m < 60; m += 30) time.add(new Option(label12(h, m), pad(h) + ':' + pad(m)));
    time.add(new Option('11:59 PM (midnight)', '23:59'));
    time.value = '23:00';
    function update() {
        var on = !!day.value;
        time.disabled = !on;
        hidden.value = on ? day.value + 'T' + time.value : '';
        if (!on) { hint.textContent = 'For a one-day offer, pick Today and your closing time.'; return; }
        var past = new Date(day.value + 'T' + time.value) <= new Date();
        hint.textContent = past ? 'This time has already passed. Pick a later time.'
            : 'The scratch card stops by itself on ' + day.options[day.selectedIndex].text + ' at ' + time.options[time.selectedIndex].text + '.';
    }
    day.addEventListener('change', update);
    time.addEventListener('change', update);
    update();
})();
function rwAddOffer() {
    var rows = document.getElementById('offerRows');
    if (rows.children.length >= 10) return;
    var t = rows.children[0].cloneNode(true);
    t.value = '';
    rows.appendChild(t);
    t.focus();
}
(function () {
    var rows = document.getElementById('slabRows');
    if (!rows) return;
    function sum() {
        var total = 0, prizes = 0;
        rows.querySelectorAll('.rw-slab').forEach(function (r) {
            var v = +r.querySelector('[name=slabAmount]').value || 0, n = +r.querySelector('[name=slabCount]').value || 0;
            var pct = r.querySelector('[name=slabUnit]').value === 'PCT';
            var a = r.querySelector('[name=slabAmount]');
            a.max = pct ? 100 : '';
            a.placeholder = pct ? '5' : '10';
            if (v) prizes += n;
            if (!pct) total += v * n;
        });
        var parts = [];
        if (prizes) parts.push('Total prizes: <b>' + prizes + '</b>');
        if (total) parts.push('Rupee budget: <b>₹' + total + '</b>');
        document.getElementById('rwBudget').innerHTML = parts.join(' · ');
        var out = +document.getElementById('rwOutOf').value || 0;
        document.getElementById('rwOutOf').min = prizes || 1;
        document.getElementById('rwOutHint').innerHTML = out && prizes
            ? (out < prizes ? 'Must be at least ' + prizes + ' (the number of prizes).'
                            : '<b>' + prizes + ' winners</b> mixed at random among <b>' + out + ' customers</b>, about 1 in ' + (Math.round(out / prizes * 10) / 10) + ' wins. The other ' + (out - prizes) + ' see “Better luck next time”.')
            : 'The prizes are mixed at random among this many customers (who reach the minimum bill); the others see “Better luck next time”.';
    }
    rows.addEventListener('input', sum);
    rows.addEventListener('change', sum);
    document.getElementById('rwOutOf').addEventListener('input', sum);
})();

/* ── Optional photo. wa.me links carry text only, so the photo goes as a link to a public
   offer page; WhatsApp shows that page's photo as a big preview card. ── */
var offerImage = null;

function uploadOfferImage(input) {
    var file = input.files && input.files[0];
    input.value = '';
    if (!file) return;
    var note = document.getElementById('attachNote'), btn = document.getElementById('attachBtn');
    note.classList.remove('err');
    if (file.size > 5 * 1024 * 1024) { note.textContent = 'Photo is bigger than 5 MB.'; note.classList.add('err'); return; }
    note.textContent = 'Uploading…';
    btn.disabled = true;
    var fd = new FormData();
    fd.append('scanner', scannerId);
    fd.append('image', file);
    fetch('${ctx}/review/offer-image', { method: 'POST', body: fd, credentials: 'same-origin' })
        .then(function (r) { return r.json(); })
        .then(function (res) {
            if (!res.path) throw new Error(res.error || 'Upload failed.');
            offerImage = res.path;
            document.getElementById('photoPreview').src = res.url;
            document.getElementById('photoWrap').hidden = false;
            document.getElementById('linkPreview').hidden = false;
            note.textContent = 'Photo added. Customers see it as a preview under your message.';
            btn.textContent = '📎 Change photo';
        })
        .catch(function (e) {
            note.textContent = e.message && e.message !== 'Failed to fetch' ? e.message : 'Upload failed. Check your internet.';
            note.classList.add('err');
        })
        .then(function () { btn.disabled = false; });
}

function removeOfferImage() {
    offerImage = null;
    document.getElementById('photoWrap').hidden = true;
    document.getElementById('linkPreview').hidden = true;
    document.getElementById('attachNote').textContent = 'Optional. JPG or PNG, up to 5 MB.';
    document.getElementById('attachBtn').textContent = '📎 Add photo';
}

/* The text that goes into WhatsApp for one customer */
function finalText(msg, name, link) {
    var text = personalise(msg, name);
    return link ? text + '\n\n📸 See the offer: ' + link : text;
}

function post(params) {
    var body = new URLSearchParams();
    Object.keys(params).forEach(function (k) {
        [].concat(params[k]).forEach(function (v) { body.append(k, v); });
    });
    return fetch(dashUrl, { method: 'POST', body: body, credentials: 'same-origin', keepalive: true })
        .then(function (r) { return r.json(); });
}

/* Confirm: save the offer to history first, then show the send list */
function openQueue() {
    var msg = document.getElementById('vipMsg').value.trim();
    if (!msg) { document.getElementById('vipMsg').focus(); return; }
    var btn = document.querySelector('#vipCompose .btn-wa');
    btn.disabled = true;
    post({ action: 'startBroadcast', scanner: scannerId, message: msg, image: offerImage || '',
           phone: picked.map(function (p) { return p.phone; }) })
        .then(function (res) {
            if (!res.ok) throw new Error();
            renderQueue(res.id, msg, picked, res.link);
        })
        .catch(function () { alert('Could not save the offer. Please check your internet and try again.'); })
        .then(function () { btn.disabled = false; });
}

/* Re-open an offer from "Offers sent" to see who got it or finish sending */
function openHistory(li) {
    var people = Array.prototype.map.call(li.querySelectorAll('.rcpt'), function (r) {
        return { name: r.dataset.name, phone: r.dataset.phone, sent: r.dataset.sent === 'true' };
    });
    renderQueue(li.dataset.id, li.dataset.message, people, li.dataset.link);
}

function renderQueue(broadcastId, msg, people, link) {
    var list = document.getElementById('queueList');
    list.innerHTML = '';
    people.forEach(function (p) {
        var li = document.createElement('li');
        var who = document.createElement('div');
        who.className = 'who';
        who.textContent = p.name;
        var small = document.createElement('small');
        small.textContent = '+91 ' + p.phone;
        who.appendChild(small);
        var a = document.createElement('a');
        a.className = 'btn btn-wa';
        a.target = '_blank';
        a.rel = 'noopener';
        a.href = 'https://wa.me/91' + p.phone + '?text=' + encodeURIComponent(finalText(msg, p.name, link));
        a.textContent = p.sent ? 'Sent ✓' : 'Send';
        if (p.sent) li.classList.add('sent');
        a.addEventListener('click', function () {
            if (li.classList.contains('sent')) return;
            li.classList.add('sent');
            a.textContent = 'Sent ✓';
            updateProgress();
            post({ action: 'markSent', broadcast: broadcastId, phone: p.phone }).catch(function () {});
        });
        li.appendChild(who);
        li.appendChild(a);
        list.appendChild(li);
    });
    updateProgress();
    showStep('vipQueue');
}

function updateProgress() {
    var total = document.querySelectorAll('#queueList li').length;
    var sent = document.querySelectorAll('#queueList li.sent').length;
    document.getElementById('queueProgress').textContent = sent + ' / ' + total + ' sent';
}
</script>
</body>
</html>
