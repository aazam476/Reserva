<%@ page contentType="text/html;charset=UTF-8" language="java" pageEncoding="UTF-8" %>
<% request.setAttribute("reservaCurrentPage", "employee.jsp"); %>
<%@ include file="authGuard.jsp" %>
<%@ page import="java.sql.*" %>
<%@ page import="java.util.*" %>
<%@ page import="java.text.*" %>
<%!
    private String escapeHtml(String s) {
        if (s == null) return "";
        return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
                .replace("\"", "&quot;").replace("'", "&#39;");
    }

    private Object[] resolveLeg(Connection conn, int scheduleId, String boardStationId, String alightStationId,
                                 Timestamp schedDeparture, Timestamp schedArrival,
                                 String schedOriginId, String schedDestId) throws Exception {
        List<Object[]> stops = new ArrayList<Object[]>();
        PreparedStatement pstmt = conn.prepareStatement(
            "SELECT station_id, arrival_datetime, departure_datetime FROM Stop WHERE schedule_id = ? ORDER BY stop_order"
        );
        pstmt.setInt(1, scheduleId);
        ResultSet rs = pstmt.executeQuery();
        while (rs.next()) {
            stops.add(new Object[] { rs.getString("station_id"), rs.getTimestamp("arrival_datetime"), rs.getTimestamp("departure_datetime") });
        }
        rs.close();
        pstmt.close();

        if (stops.isEmpty()) {
            stops.add(new Object[] { schedOriginId, null, schedDeparture });
            stops.add(new Object[] { schedDestId, schedArrival, null });
        }

        int boardIdx = -1, alightIdx = -1;
        for (int i = 0; i < stops.size(); i++) {
            String stId = (String) stops.get(i)[0];
            if (stId.equals(boardStationId))  boardIdx  = i;
            if (stId.equals(alightStationId)) alightIdx = i;
        }
        if (boardIdx == -1 || alightIdx == -1 || boardIdx >= alightIdx) {
            return null;
        }

        Timestamp boardTime = (Timestamp) stops.get(boardIdx)[2];
        if (boardTime == null) boardTime = (Timestamp) stops.get(boardIdx)[1];
        Timestamp alightTime = (Timestamp) stops.get(alightIdx)[1];
        if (alightTime == null) alightTime = (Timestamp) stops.get(alightIdx)[2];
        if (boardTime == null || alightTime == null) {
            return null;
        }

        int totalSegments = stops.size() - 1;
        int legSegments = alightIdx - boardIdx;
        double fareFraction = (totalSegments > 0) ? ((double) legSegments / totalSegments) : 1.0;

        return new Object[] { boardTime, alightTime, Double.valueOf(fareFraction) };
    }
%>
<%
    String formAction = request.getParameter("formAction");
    String empNotice = null;
    String empError = null;
    String returnPage = "dashboard";
    String returnExtraParams = "";

    if ("POST".equalsIgnoreCase(request.getMethod()) && formAction != null) {

        Connection conn = null;
        PreparedStatement stmt = null;

        try {
            String url = "jdbc:mysql://db:3306/train_reservation";
            Class.forName("com.mysql.jdbc.Driver").newInstance();
            conn = DriverManager.getConnection(url, "root", "rootpassword");

            if ("addSchedule".equals(formAction)) {
                returnPage = "schedules";

                String trainId = request.getParameter("trainId");
                String sql = "SELECT train_id FROM Train WHERE train_id = ?";
                stmt = conn.prepareStatement(sql);
                stmt.setString(1, trainId);
                ResultSet rs = stmt.executeQuery();
                boolean trainExists = rs.next();
                rs.close();
                stmt.close();

                if (!trainExists) {
                    sql = "INSERT INTO Train (train_id) VALUES (?)";
                    stmt = conn.prepareStatement(sql);
                    stmt.setString(1, trainId);
                    stmt.executeUpdate();
                    stmt.close();
                }

                String transitLineId = request.getParameter("transitLineId");
                sql = "SELECT origin_station_id, dest_station_id FROM TransitLine WHERE transit_line_id = ?";
                stmt = conn.prepareStatement(sql);
                stmt.setString(1, transitLineId);
                rs = stmt.executeQuery();
                rs.next();
                String originStationId = rs.getString("origin_station_id");
                String destStationId = rs.getString("dest_station_id");
                rs.close();
                stmt.close();

                sql = "INSERT INTO Schedule (train_id, transit_line_id, origin_station_id, dest_station_id, departure_datetime, arrival_datetime) VALUES (?, ?, ?, ?, ?, ?)";
                stmt = conn.prepareStatement(sql);
                stmt.setString(1, trainId);
                stmt.setString(2, transitLineId);
                stmt.setString(3, originStationId);
                stmt.setString(4, destStationId);
                stmt.setString(5, request.getParameter("departure").replace("T", " ") + ":00");
                stmt.setString(6, request.getParameter("arrival").replace("T", " ") + ":00");
                stmt.executeUpdate();
                empNotice = "Schedule added.";

            } else if ("editSchedule".equals(formAction)) {
                returnPage = "schedules";
                String sql = "UPDATE Schedule SET departure_datetime = ?, arrival_datetime = ? WHERE schedule_id = ?";
                stmt = conn.prepareStatement(sql);
                stmt.setString(1, request.getParameter("departure").replace("T", " ") + ":00");
                stmt.setString(2, request.getParameter("arrival").replace("T", " ") + ":00");
                stmt.setString(3, request.getParameter("scheduleId"));
                stmt.executeUpdate();
                empNotice = "Schedule updated.";

            } else if ("deleteSchedule".equals(formAction)) {
                returnPage = "schedules";
                String sql = "DELETE FROM Schedule WHERE schedule_id = ?";
                stmt = conn.prepareStatement(sql);
                stmt.setString(1, request.getParameter("scheduleId"));
                stmt.executeUpdate();
                empNotice = "Schedule removed.";

            } else if ("replyInquiry".equals(formAction)) {
                returnPage = "support";
                String sql = "UPDATE Question SET answer_text = ?, rep_username = ? WHERE question_id = ?";
                stmt = conn.prepareStatement(sql);
                stmt.setString(1, request.getParameter("answerText"));
                stmt.setString(2, (String) session.getAttribute("username"));
                stmt.setString(3, request.getParameter("questionId"));
                stmt.executeUpdate();
                empNotice = "Reply sent.";

            } else if ("addFaq".equals(formAction)) {
              returnPage = "faq";
              String sql = "INSERT INTO FAQ (question_text, answer_text) VALUES (?, ?)";
              stmt = conn.prepareStatement(sql);
              stmt.setString(1, request.getParameter("questionText"));
              stmt.setString(2, request.getParameter("answerText"));
              stmt.executeUpdate();
              empNotice = "FAQ added.";

            } else if ("editFaq".equals(formAction)) {
              returnPage = "faq";
              String sql = "UPDATE FAQ SET answer_text = ? WHERE faq_id = ?";
              stmt = conn.prepareStatement(sql);
              stmt.setString(1, request.getParameter("answerText"));
              stmt.setString(2, request.getParameter("faqId"));
              stmt.executeUpdate();
              empNotice = "FAQ updated.";

            } else if ("deleteFaq".equals(formAction)) {
              returnPage = "faq";
              String sql = "DELETE FROM FAQ WHERE faq_id = ?";
              stmt = conn.prepareStatement(sql);
              stmt.setString(1, request.getParameter("faqId"));
              stmt.executeUpdate();
              empNotice = "FAQ removed.";

            } else if ("addStation".equals(formAction)) {
              returnPage = "stations";
              String sql = "INSERT INTO Station (name, city, state) VALUES (?, ?, ?)";
              stmt = conn.prepareStatement(sql);
              stmt.setString(1, request.getParameter("stationName"));
              stmt.setString(2, request.getParameter("stationCity"));
              stmt.setString(3, request.getParameter("stationState"));
              stmt.executeUpdate();
              empNotice = "Station added.";

            } else if ("deleteStation".equals(formAction)) {
              returnPage = "stations";
              String sql = "DELETE FROM Station WHERE station_id = ?";
              stmt = conn.prepareStatement(sql);
              stmt.setString(1, request.getParameter("stationId"));
              stmt.executeUpdate();
              empNotice = "Station removed.";

            } else if ("addLine".equals(formAction)) {
                returnPage = "transit-lines";
                String sql = "INSERT INTO TransitLine (line_name, origin_station_id, dest_station_id, base_fare) VALUES (?, ?, ?, ?)";
                stmt = conn.prepareStatement(sql);
                stmt.setString(1, request.getParameter("lineName"));
                stmt.setString(2, request.getParameter("originStationId"));
                stmt.setString(3, request.getParameter("destStationId"));
                stmt.setString(4, request.getParameter("baseFare"));
                stmt.executeUpdate();
                empNotice = "Transit line added.";

            } else if ("editLine".equals(formAction)) {
                returnPage = "transit-lines";
                String sql = "UPDATE TransitLine SET line_name = ?, base_fare = ? WHERE transit_line_id = ?";
                stmt = conn.prepareStatement(sql);
                stmt.setString(1, request.getParameter("lineName"));
                stmt.setString(2, request.getParameter("baseFare"));
                stmt.setString(3, request.getParameter("transitLineId"));
                stmt.executeUpdate();
                empNotice = "Transit line updated.";

            } else if ("deleteLine".equals(formAction)) {
                returnPage = "transit-lines";
                String sql = "DELETE FROM TransitLine WHERE transit_line_id = ?";
                stmt = conn.prepareStatement(sql);
                stmt.setString(1, request.getParameter("transitLineId"));
                stmt.executeUpdate();
                empNotice = "Transit line removed.";

            } else if ("addStop".equals(formAction)) {
                returnPage = "schedules";
                returnExtraParams = "&stopScheduleId=" + request.getParameter("stopScheduleId");
                String sql = "INSERT INTO Stop (schedule_id, station_id, stop_order, arrival_datetime, departure_datetime) VALUES (?, ?, ?, ?, ?)";
                stmt = conn.prepareStatement(sql);
                stmt.setString(1, request.getParameter("stopScheduleId"));
                stmt.setString(2, request.getParameter("stopStationId"));
                stmt.setString(3, request.getParameter("stopOrder"));
                String stopArrival = request.getParameter("stopArrival");
                String stopDeparture = request.getParameter("stopDeparture");
                stmt.setString(4, (stopArrival == null || stopArrival.trim().length() == 0) ? null : stopArrival.replace("T", " ") + ":00");
                stmt.setString(5, (stopDeparture == null || stopDeparture.trim().length() == 0) ? null : stopDeparture.replace("T", " ") + ":00");
                stmt.executeUpdate();
                empNotice = "Stop added.";

            } else if ("deleteStop".equals(formAction)) {
                returnPage = "schedules";
                returnExtraParams = "&stopScheduleId=" + request.getParameter("stopScheduleId");
                String sql = "DELETE FROM Stop WHERE schedule_id = ? AND station_id = ?";
                stmt = conn.prepareStatement(sql);
                stmt.setString(1, request.getParameter("stopScheduleId"));
                stmt.setString(2, request.getParameter("stopStationId"));
                stmt.executeUpdate();
                empNotice = "Stop removed.";

            } else {
                empError = "Unrecognized action requested.";
            }

        } catch (Exception e) {
            empError = "Action failed: " + e.getMessage();
        } finally {
            if (stmt != null) try { stmt.close(); } catch (Exception e) {}
            if (conn != null) try { conn.close(); } catch (Exception e) {}
        }

        if (empError == null) {
            response.sendRedirect(request.getContextPath() + "/employee.jsp?page=" + returnPage
                + returnExtraParams
                + "&notice=" + java.net.URLEncoder.encode(empNotice, "UTF-8"));
            return;
        }
    }

    if (empNotice == null && request.getParameter("notice") != null) {
        empNotice = request.getParameter("notice");
    }
    String requestedPage = request.getParameter("page");
    if (requestedPage == null) { requestedPage = "dashboard"; }

    String searchOrigin = request.getParameter("originStationId");
    String searchDest = request.getParameter("destStationId");
    String searchDate = request.getParameter("travelDate");
    boolean hasSearch = searchOrigin != null && searchOrigin.length() > 0
            && searchDest != null && searchDest.length() > 0
            && searchDate != null && searchDate.length() > 0;
    List<String[]> searchResults = new ArrayList<String[]>();

    if (hasSearch) {
        Connection conn = null;
        PreparedStatement stmt = null;
        ResultSet rs = null;
        try {
            String url = "jdbc:mysql://db:3306/train_reservation";
            Class.forName("com.mysql.jdbc.Driver").newInstance();
            conn = DriverManager.getConnection(url, "root", "rootpassword");

            String sql = "SELECT s.schedule_id, s.train_id, s.origin_station_id, s.dest_station_id, " +
                    "s.departure_datetime, s.arrival_datetime, tl.line_name, tl.base_fare " +
                    "FROM Schedule s JOIN TransitLine tl ON s.transit_line_id = tl.transit_line_id " +
                    "WHERE (s.origin_station_id = ? OR EXISTS (SELECT 1 FROM Stop bst WHERE bst.schedule_id = s.schedule_id AND bst.station_id = ?)) " +
                    "AND (s.dest_station_id = ? OR EXISTS (SELECT 1 FROM Stop ast WHERE ast.schedule_id = s.schedule_id AND ast.station_id = ?)) " +
                    "AND s.arrival_datetime >= NOW() " +
                    "ORDER BY s.departure_datetime";
            stmt = conn.prepareStatement(sql);
            stmt.setString(1, searchOrigin);
            stmt.setString(2, searchOrigin);
            stmt.setString(3, searchDest);
            stmt.setString(4, searchDest);
            rs = stmt.executeQuery();

            SimpleDateFormat timeFmt = new SimpleDateFormat("h:mm a");
            SimpleDateFormat dateKeyFmt = new SimpleDateFormat("yyyy-MM-dd");
            while (rs.next()) {
                int scheduleId = rs.getInt("schedule_id");
                Timestamp schedDeparture = rs.getTimestamp("departure_datetime");
                Timestamp schedArrival = rs.getTimestamp("arrival_datetime");
                String schedOriginId = String.valueOf(rs.getInt("origin_station_id"));
                String schedDestId = String.valueOf(rs.getInt("dest_station_id"));

                Object[] leg = resolveLeg(conn, scheduleId, searchOrigin, searchDest,
                                           schedDeparture, schedArrival, schedOriginId, schedDestId);
                if (leg == null) { continue; }

                Timestamp boardTime  = (Timestamp) leg[0];
                Timestamp alightTime = (Timestamp) leg[1];
                double fareFraction  = ((Double) leg[2]).doubleValue();

                if (!dateKeyFmt.format(boardTime).equals(searchDate)) { continue; }

                double legFare = rs.getDouble("base_fare") * fareFraction;

                searchResults.add(new String[] {
                    String.valueOf(scheduleId), String.valueOf(rs.getInt("train_id")), rs.getString("line_name"),
                    timeFmt.format(boardTime),
                    timeFmt.format(alightTime),
                    String.format(java.util.Locale.US, "%.2f", legFare)
                });
            }
        } catch (Exception e) {
            if (empError == null) { empError = "Search failed: " + e.getMessage(); }
        } finally {
            if (rs != null)   try { rs.close(); }   catch (Exception e) {}
            if (stmt != null) try { stmt.close(); } catch (Exception e) {}
            if (conn != null) try { conn.close(); } catch (Exception e) {}
        }
    }

    String manifestLine = request.getParameter("manifestLine");
    String manifestDate = request.getParameter("manifestDate");
    boolean hasManifest = manifestLine != null && manifestLine.length() > 0
            && manifestDate != null && manifestDate.length() > 0;
    List<String[]> manifestResults = new ArrayList<String[]>();

    if (hasManifest) {
        Connection conn = null;
        PreparedStatement stmt = null;
        ResultSet rs = null;
        try {
            String url = "jdbc:mysql://db:3306/train_reservation";
            Class.forName("com.mysql.jdbc.Driver").newInstance();
            conn = DriverManager.getConnection(url, "root", "rootpassword");

            String sql = "SELECT u.firstname, u.lastname, u.email, r.reservation_num, r.status " +
                    "FROM Reservation r JOIN User u ON r.username = u.username " +
                    "JOIN Schedule s ON r.schedule_id = s.schedule_id " +
                    "WHERE s.transit_line_id = ? AND DATE(s.departure_datetime) = ? " +
                    "ORDER BY u.lastname, u.firstname";
            stmt = conn.prepareStatement(sql);
            stmt.setString(1, manifestLine);
            stmt.setString(2, manifestDate);
            rs = stmt.executeQuery();
            while (rs.next()) {
                manifestResults.add(new String[] {
                    rs.getString("firstname"), rs.getString("lastname"), rs.getString("email"),
                    rs.getString("reservation_num"), rs.getString("status")
                });
            }
        } catch (Exception e) {
            if (empError == null) { empError = "Manifest generation failed: " + e.getMessage(); }
        } finally {
            if (rs != null)   try { rs.close(); }   catch (Exception e) {}
            if (stmt != null) try { stmt.close(); } catch (Exception e) {}
            if (conn != null) try { conn.close(); } catch (Exception e) {}
        }
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>Dashboard - Reserva Rail</title>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&amp;display=swap" rel="stylesheet">
<link href="https://fonts.googleapis.com/css2?family=Material+Symbols+Outlined:wght,FILL@100..700,0..1&amp;display=block" rel="stylesheet">
<style>
:root {
  --surface-container-high: #dee8ff;
  --on-error-container: #93000a;
  --surface: #f9f9ff;
  --on-tertiary: #ffffff;
  --on-primary: #ffffff;
  --inverse-on-surface: #ecf1ff;
  --on-surface: #111c2d;
  --on-error: #ffffff;
  --tertiary-fixed: #e0e3e5;
  --on-secondary: #ffffff;
  --secondary-fixed: #d3e4fe;
  --primary-fixed-dim: #bec6e0;
  --secondary-container: #d0e1fb;
  --on-secondary-fixed-variant: #38485d;
  --on-primary-fixed: #131b2e;
  --surface-container-low: #f0f3ff;
  --outline-variant: #c6c6cd;
  --on-tertiary-fixed: #191c1e;
  --on-primary-container: #7c839b;
  --on-primary-fixed-variant: #3f465c;
  --inverse-surface: #263143;
  --on-tertiary-container: #818486;
  --background: #f9f9ff;
  --surface-container-highest: #d8e3fb;
  --secondary: #505f76;
  --on-tertiary-fixed-variant: #444749;
  --inverse-primary: #bec6e0;
  --primary: #000000;
  --surface-dim: #cfdaf2;
  --surface-bright: #f9f9ff;
  --on-secondary-container: #54647a;
  --tertiary: #000000;
  --error-container: #ffdad6;
  --surface-tint: #565e74;
  --primary-fixed: #dae2fd;
  --surface-variant: #d8e3fb;
  --outline: #76777d;
  --on-surface-variant: #45464d;
  --surface-container: #e7eeff;
  --on-background: #111c2d;
  --surface-container-lowest: #ffffff;
  --primary-container: #131b2e;
  --secondary-fixed-dim: #b7c8e1;
  --error: #ba1a1a;
  --on-secondary-fixed: #0b1c30;
  --tertiary-container: #191c1e;
  --tertiary-fixed-dim: #c4c7c9;

  --radius: 0.125rem;
  --radius-lg: 0.25rem;
  --radius-xl: 0.5rem;
  --radius-full: 0.75rem;

  --space-xs: 4px;
  --space-sm: 8px;
  --space-md: 16px;
  --space-lg: 24px;
  --space-xl: 40px;
  --space-2xl: 64px;
  --gutter: 24px;
  --max-width: 1200px;
}

* { box-sizing: border-box; }
html, body { height: 100%; }
body {
  margin: 0;
  font-family: 'Inter', sans-serif;
  background-color: var(--background);
  color: var(--on-background);
  overflow: hidden;
}
h1, h2, h3, p, form { margin: 0; }
button { font: inherit; border: none; background: none; cursor: pointer; color: inherit; }
input, select, textarea { font-family: inherit; color: inherit; }
a { text-decoration: none; color: inherit; }
table { border-collapse: collapse; width: 100%; }

.material-symbols-outlined {
  font-variation-settings: 'FILL' 0, 'wght' 400, 'GRAD' 0, 'opsz' 24;
  vertical-align: middle;
}

.app-shell { display: flex; height: 100vh; overflow: hidden; }

.side-nav {
  display: flex;
  flex-direction: column;
  width: 256px;
  flex-shrink: 0;
  height: 100%;
  padding: var(--space-lg);
  background-color: var(--surface-container-lowest);
  border-right: 1px solid var(--tertiary-fixed);
  overflow-y: auto;
  z-index: 70;
}
@media (max-width: 767px) {
  .side-nav {
    position: fixed;
    top: 0;
    left: 0;
    bottom: 0;
    transform: translateX(-100%);
    transition: transform 0.2s ease;
    box-shadow: 4px 0 16px rgba(0, 0, 0, 0.15);
  }
  .side-nav.open { transform: translateX(0); }
}
.side-nav-backdrop {
  display: none;
  position: fixed;
  inset: 0;
  background: rgba(17, 28, 45, 0.4);
  z-index: 65;
}
.side-nav-backdrop.open { display: block; }
@media (min-width: 768px) {
  .side-nav-backdrop { display: none !important; }
}

.side-nav-brand { display: flex; align-items: center; gap: var(--space-md); margin-bottom: var(--space-xl); }
.brand-mark { width: 40px; height: 40px; background-color: var(--primary); border-radius: var(--radius-xl); display: flex; align-items: center; justify-content: center; flex-shrink: 0; }
.brand-mark .material-symbols-outlined { color: var(--on-primary); }
.side-nav-brand h1 { font-size: 24px; line-height: 32px; font-weight: 700; color: var(--primary); }
.side-nav-brand p { font-size: 12px; line-height: 16px; letter-spacing: 0.05em; font-weight: 600; color: var(--on-surface-variant); margin-top: var(--space-xs); }

.side-nav-cta {
  width: 100%;
  display: flex;
  align-items: center;
  justify-content: center;
  gap: var(--space-sm);
  background-color: var(--primary);
  color: var(--on-primary);
  padding: var(--space-sm) var(--space-md);
  border-radius: var(--radius-lg);
  font-size: 14px;
  line-height: 20px;
  letter-spacing: 0.01em;
  font-weight: 600;
  margin-bottom: var(--space-xl);
  transition: background-color 0.15s;
}
.side-nav-cta:hover { background-color: var(--primary-container); }

.side-nav-links { display: flex; flex-direction: column; gap: var(--space-sm); flex: 1 1 auto; }
.side-nav-link {
  display: flex;
  align-items: center;
  gap: var(--space-md);
  padding: var(--space-sm) var(--space-md);
  border-radius: var(--radius-lg);
  color: var(--secondary);
  font-size: 16px;
  line-height: 24px;
  transition: background-color 0.2s, color 0.2s;
}
.side-nav-link:hover { background-color: var(--surface-container-high); }
.side-nav-link.active {
  background-color: var(--secondary-fixed);
  color: var(--on-secondary-fixed);
  font-weight: 600;
}

.side-nav-footer {
  display: flex;
  flex-direction: column;
  gap: var(--space-sm);
  margin-top: var(--space-lg);
  padding-top: var(--space-lg);
  border-top: 1px solid var(--tertiary-fixed);
}

.main-area { flex: 1 1 auto; display: flex; flex-direction: column; min-width: 0; height: 100%; }

.mobile-topbar, .desktop-topbar {
  flex-shrink: 0;
  height: 64px;
  display: flex;
  align-items: center;
  justify-content: space-between;
  padding: 0 var(--gutter);
  background-color: var(--surface-container-lowest);
  border-bottom: 1px solid var(--tertiary-fixed);
  box-shadow: 0 1px 2px rgba(0, 0, 0, 0.05);
  position: sticky;
  top: 0;
  z-index: 40;
}
.mobile-topbar { display: flex; }
.desktop-topbar { display: none; }
@media (min-width: 768px) {
  .mobile-topbar { display: none; }
  .desktop-topbar { display: flex; }
}
.mobile-topbar-left, .mobile-topbar-right, .desktop-topbar-right { display: flex; align-items: center; gap: var(--space-md); }
.topbar-brand { font-size: 24px; line-height: 32px; font-weight: 700; color: var(--primary); }

.icon-btn {
  color: var(--on-surface-variant);
  padding: var(--space-xs);
  display: inline-flex;
  align-items: center;
  justify-content: center;
  transition: color 0.15s;
}
.icon-btn:hover { color: var(--primary); }

.topbar-search { position: relative; width: 384px; max-width: 100%; }
.topbar-search input {
  width: 100%;
  padding: var(--space-sm) var(--space-md);
  border-radius: var(--radius-lg);
  border: 1px solid var(--outline-variant);
  background-color: var(--surface-container-low);
  font-size: 16px;
  outline: none;
  transition: box-shadow 0.15s, border-color 0.15s;
}
.topbar-search input:focus { border-color: var(--primary); box-shadow: 0 0 0 1px var(--primary); }

.topbar-avatar { width: 32px; height: 32px; border-radius: 50%; object-fit: cover; border: 1px solid var(--tertiary-fixed); }

.content-wrap { flex: 1 1 auto; overflow-y: auto; }
.page { display: none; }
.page.active { display: block; }
#page-dashboard { padding: var(--gutter); }
#page-schedules, #page-support, #page-transit-lines { padding: var(--space-md); }
@media (min-width: 768px) {
  #page-schedules, #page-support, #page-transit-lines { padding: var(--gutter); }
}
.content-inner { max-width: var(--max-width); margin: 0 auto; }
#page-support .content-inner { max-width: 1600px; }

.page-title-row {
  display: flex;
  flex-direction: column;
  gap: var(--space-md);
  margin-bottom: var(--space-lg);
}
@media (min-width: 640px) { .page-title-row { flex-direction: row; align-items: flex-end; justify-content: space-between; } }
.page-title { font-size: 28px; line-height: 36px; font-weight: 600; color: var(--on-surface); }
@media (min-width: 768px) { .page-title { font-size: 32px; line-height: 40px; letter-spacing: -0.01em; } }
.page-subtitle { font-size: 16px; line-height: 24px; color: var(--on-surface-variant); margin-top: var(--space-xs); }

.card {
  background-color: var(--surface-container-lowest);
  border: 1px solid var(--tertiary-fixed);
  border-radius: var(--radius-xl);
  box-shadow: 0px 4px 12px rgba(15, 23, 42, 0.08);
}
.card-header {
  padding: var(--space-md);
  border-bottom: 1px solid var(--tertiary-fixed);
  background-color: var(--surface-container-low);
  display: flex;
  justify-content: space-between;
  align-items: center;
}
.card-header h3 { font-size: 24px; line-height: 32px; font-weight: 600; color: var(--on-surface); }
.card-body { padding: var(--space-lg); }

.btn-primary {
  display: inline-flex;
  align-items: center;
  justify-content: center;
  gap: var(--space-sm);
  background-color: var(--primary);
  color: var(--on-primary);
  font-size: 14px;
  line-height: 20px;
  letter-spacing: 0.01em;
  font-weight: 500;
  padding: var(--space-sm) var(--space-lg);
  border-radius: var(--radius-lg);
  transition: background-color 0.15s;
}
.btn-primary:hover { background-color: var(--inverse-surface); }
.btn-outline {
  display: inline-flex;
  align-items: center;
  gap: var(--space-sm);
  border: 1px solid var(--outline-variant);
  color: var(--on-surface);
  font-size: 14px;
  line-height: 20px;
  letter-spacing: 0.01em;
  font-weight: 500;
  padding: var(--space-sm) var(--space-md);
  border-radius: var(--radius-lg);
  transition: background-color 0.15s;
}
.btn-outline:hover { background-color: var(--surface-container-low); }
.btn-link { color: var(--primary); font-size: 14px; line-height: 20px; letter-spacing: 0.01em; font-weight: 500; }

.field { display: flex; flex-direction: column; gap: var(--space-xs); }
.field label { font-size: 12px; line-height: 16px; letter-spacing: 0.05em; font-weight: 600; color: var(--on-surface-variant); }
.field-input-wrap { position: relative; }
.field-input {
  width: 100%;
  padding: var(--space-sm) var(--space-md);
  background-color: var(--surface);
  border: 1px solid var(--outline-variant);
  border-radius: var(--radius-lg);
  font-size: 16px;
  outline: none;
  transition: all 0.15s;
}
.field-input:focus { border-color: var(--primary); box-shadow: 0 0 0 2px var(--primary-fixed); }

.dashboard-search-grid { display: grid; grid-template-columns: 1fr; gap: var(--space-md); margin-bottom: var(--space-md); }
@media (min-width: 768px) { .dashboard-search-grid { grid-template-columns: repeat(2, 1fr); } }
.dashboard-search-grid.spaced { margin-bottom: var(--space-lg); }

.empty-results {
  flex: 1 1 auto;
  min-height: 200px;
  background-color: var(--surface-container);
  border: 1px dashed var(--outline-variant);
  border-radius: var(--radius-lg);
  display: flex;
  flex-direction: column;
  align-items: center;
  justify-content: center;
  padding: var(--space-lg);
  text-align: center;
}
.empty-results .material-symbols-outlined { font-size: 48px; color: var(--on-surface-variant); margin-bottom: var(--space-sm); }
.empty-results p { max-width: 384px; color: var(--on-surface-variant); }

.data-table { text-align: left; }
.data-table th, .data-table td { padding: var(--space-md); }
.data-table tbody tr { border-bottom: 1px solid var(--tertiary-fixed); transition: background-color 0.15s; }
.data-table tbody tr:last-child { border-bottom: none; }
.data-table tbody tr:hover { background-color: var(--surface-container-low); }

.schedules-table thead, .support-table thead { background-color: var(--surface-container-low); border-bottom: 1px solid var(--tertiary-fixed); }
.schedules-table thead th {
  font-size: 12px; line-height: 16px; letter-spacing: 0.05em; font-weight: 600;
  color: var(--on-surface-variant); text-transform: uppercase;
}
.support-table thead th {
  font-size: 12px; line-height: 16px; letter-spacing: 0.05em; font-weight: 600;
  color: var(--secondary); text-transform: uppercase;
}
.reports-table thead tr { border-bottom: 1px solid var(--tertiary-fixed); }
.reports-table thead th { font-size: 12px; line-height: 16px; font-weight: 600; color: var(--on-surface-variant); }

.status-dot { width: 12px; height: 12px; border-radius: 999px; display: inline-block; }
.status-dot.dot-primary { background-color: var(--primary); }
.status-dot.dot-muted { background-color: var(--outline-variant); }

.badge { display: inline-flex; align-items: center; gap: 4px; padding: 4px 8px; border-radius: var(--radius-full); font-size: 12px; }
.badge-secondary { background-color: var(--secondary-container); color: var(--on-secondary-container); }
.badge-error { background-color: var(--error-container); color: var(--on-error-container); }
.badge-neutral { background-color: var(--surface-variant); color: var(--on-surface-variant); }
.badge-subtle { background-color: var(--surface-container-high); color: var(--primary); }
.badge-subtle .material-symbols-outlined { font-size: 14px; }

.table-action-btn { color: var(--on-surface-variant); transition: color 0.15s; }
.table-action-btn:hover.danger { color: var(--error); }
.table-action-btn:hover { color: var(--primary); }

.pagination-footer {
  padding: var(--space-md);
  border-top: 1px solid var(--tertiary-fixed);
  display: flex;
  justify-content: space-between;
  align-items: center;
  background-color: var(--surface-container-lowest);
}
.pagination-footer span { font-size: 12px; color: var(--on-surface-variant); }
.pagination-btn {
  padding: 4px 12px;
  border: 1px solid var(--outline-variant);
  border-radius: var(--radius);
  background-color: var(--surface-container-lowest);
  color: var(--on-surface);
  font-size: 13px;
}
.pagination-btn:hover:not(:disabled) { background-color: var(--surface-container-low); }
.pagination-btn:disabled { background-color: var(--surface-container-low); color: var(--on-surface-variant); opacity: 0.5; cursor: not-allowed; }

.results-count { font-size: 12px; color: var(--on-surface-variant); background-color: var(--surface-container-high); padding: 4px 8px; border-radius: var(--radius-full); }

.manifest-tool { display: flex; flex-direction: column; gap: var(--space-lg); }
@media (min-width: 768px) { .manifest-tool { flex-direction: row; align-items: flex-end; } }
.manifest-tool .field { flex: 1 1 0; width: 100%; }
.select-wrap { position: relative; }
.select-input {
  width: 100%;
  height: 42px;
  padding: 0 var(--space-md);
  background-color: var(--surface);
  border: 1px solid var(--outline-variant);
  border-radius: var(--radius-lg);
  font-size: 16px;
  appearance: none;
  outline: none;
  transition: border-color 0.15s, box-shadow 0.15s;
}
.select-input:focus { border-color: var(--primary); box-shadow: 0 0 0 1px var(--primary); }
.date-input {
  width: 100%;
  height: 42px;
  padding: 0 var(--space-md);
  background-color: var(--surface);
  border: 1px solid var(--outline-variant);
  border-radius: var(--radius-lg);
  font-size: 16px;
  outline: none;
  transition: border-color 0.15s, box-shadow 0.15s;
}
.date-input:focus { border-color: var(--primary); box-shadow: 0 0 0 1px var(--primary); }
.manifest-submit {
  height: 42px;
  width: 100%;
  font-weight: 700;
}

.text-right { text-align: right; }
.text-muted { color: var(--on-surface-variant); }
.text-secondary-color { color: var(--secondary); }
.cell-medium { font-weight: 500; }
.cell-strong { font-weight: 700; }
.mono-id { color: var(--on-surface-variant); font-family: monospace, monospace; font-size: 14px; }
.icon-20 { font-size: 20px; }
.table-scroll { overflow-x: auto; }

.page-title-row.spaced { margin-bottom: var(--space-xl); }
.page-title.fixed-lg { font-size: 32px; line-height: 40px; letter-spacing: -0.01em; }

.section-title { font-size: 24px; line-height: 32px; font-weight: 600; color: var(--on-surface); margin-bottom: var(--space-md); }
.section-title.spaced { margin-bottom: var(--space-lg); }
.card-title-sm { font-size: 16px; line-height: 20px; font-weight: 600; }

.field-label-plain { text-transform: none; letter-spacing: normal; font-weight: 500; color: var(--on-surface-variant); }

.reports-table th { width: 25%; }

.card.clip { overflow: hidden; }
.card.fill, .card.fill .card-body { display: flex; flex-direction: column; }
.card.fill .card-body { flex: 1 1 auto; }


.staff-alert { padding: var(--space-sm) var(--space-md); border-radius: 6px; font-size: 14px; margin-bottom: var(--space-lg); }
.staff-alert-error { background-color: var(--error-container); color: var(--error); }
.staff-alert-success { background-color: #dcfce7; color: #15803d; }
.staff-form-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(180px, 1fr)); gap: var(--space-md); padding: 0 var(--space-md) var(--space-md); }
</style>
</head>
<body>

<div class="app-shell">

  <nav class="side-nav" id="sideNav">
      <div class="side-nav-brand">
        <div class="brand-mark"><span class="material-symbols-outlined">directions_railway</span></div>
        <div>
          <h1>Reserva</h1>
          <p>Employee Panel</p>
        </div>
      </div>

    <div class="side-nav-links">
      <a href="#dashboard" class="side-nav-link<%= "dashboard".equals(requestedPage) ? " active" : "" %>" data-page="dashboard">
        <span class="material-symbols-outlined">dashboard</span> Dashboard
      </a>
      <a href="#stations" class="side-nav-link<%= "stations".equals(requestedPage) ? " active" : "" %>" data-page="stations">
        <span class="material-symbols-outlined">train</span> Stations
      </a>
      <a href="#transit-lines" class="side-nav-link<%= "transit-lines".equals(requestedPage) ? " active" : "" %>" data-page="transit-lines">
        <span class="material-symbols-outlined">directions_railway</span> Transit Lines
      </a>
      <a href="#schedules" class="side-nav-link<%= "schedules".equals(requestedPage) ? " active" : "" %>" data-page="schedules">
        <span class="material-symbols-outlined">calendar_month</span> Schedules
      </a>
      <a href="#support" class="side-nav-link<%= "support".equals(requestedPage) ? " active" : "" %>" data-page="support">
        <span class="material-symbols-outlined">support_agent</span> Support
      </a>
      <a href="#faq" class="side-nav-link<%= "faq".equals(requestedPage) ? " active" : "" %>" data-page="faq">
        <span class="material-symbols-outlined">question_answer</span> FAQ Management
      </a>
    </div>

    <div class="side-nav-footer">
      <a href="<%= request.getContextPath() %>/logout.jsp" class="side-nav-link">
        <span class="material-symbols-outlined">logout</span> Logout
      </a>
    </div>
  </nav>

  <div class="side-nav-backdrop" id="sideNavBackdrop"></div>

  <div class="main-area">

    <header class="mobile-topbar">
      <div class="mobile-topbar-left">
        <button class="icon-btn" id="menuToggle" aria-label="Open navigation">
          <span class="material-symbols-outlined">menu</span>
        </button>
        <h1 class="topbar-brand">Reserva</h1>
      </div>
      <div class="mobile-topbar-right">
        <button class="icon-btn"><span class="material-symbols-outlined">notifications</span></button>
        <img class="topbar-avatar" alt="Support Representative Avatar" src="https://lh3.googleusercontent.com/aida-public/AB6AXuAjstEpwTqmF56q1mfrOtJgV5_U3GsOCbkU94BPe5fkKf47MrSseerHvIrNMcD4KIQS4frpQojkXQz6ZMSFazTBlPIRwk5RzWlOUrWu-h7oifdxJA8zbzVvOYBfPMvh9yyBhv8jO9x2phCefyIbprVWMr2ob4KhhFz5bSXKjWUGO6DjC2biwxjpq5ZbtNqJQwVUXxThC-OExDRe5ILJEt0iQRIsdYf7VuXmlSqDiV4ZphJr5xx2MdC-">
      </div>
    </header>

    <header class="desktop-topbar">
    </header>

    <div class="content-wrap">

            <%
                List<String[]> stationOptions = new ArrayList<String[]>();
                Connection stnConn = null;
                Statement stnStmt = null;
                ResultSet stnRs = null;
                try {
                    String url = "jdbc:mysql://db:3306/train_reservation";
                    Class.forName("com.mysql.jdbc.Driver").newInstance();
                    stnConn = DriverManager.getConnection(url, "root", "rootpassword");
                    stnStmt = stnConn.createStatement();
                    stnRs = stnStmt.executeQuery("SELECT station_id, name, city FROM Station ORDER BY name");
                    while (stnRs.next()) {
                        stationOptions.add(new String[] { stnRs.getString("station_id"), stnRs.getString("name"), stnRs.getString("city") });
                    }
                } catch (Exception e) {
                    if (empError == null) { empError = "Could not load stations: " + e.getMessage(); }
                } finally {
                    if (stnRs != null)   try { stnRs.close(); }   catch (Exception e) {}
                    if (stnStmt != null) try { stnStmt.close(); } catch (Exception e) {}
                    if (stnConn != null) try { stnConn.close(); } catch (Exception e) {}
                }
            %>
            <%
                String boardStationId = request.getParameter("boardStationId");
                boolean hasBoardStation = boardStationId != null && boardStationId.length() > 0;
                String boardStationName = null;
                List<String[]> departureBoard = new ArrayList<String[]>();
                List<String[]> arrivalBoard = new ArrayList<String[]>();

                if (hasBoardStation) {
                    for (String[] st : stationOptions) {
                        if (st[0].equals(boardStationId)) { boardStationName = st[1] + ", " + st[2]; break; }
                    }

                    Connection boardConn = null;
                    PreparedStatement boardStmt = null;
                    ResultSet boardRs = null;
                    SimpleDateFormat boardFmt = new SimpleDateFormat("MMM d, h:mm a");
                    try {
                        String url = "jdbc:mysql://db:3306/train_reservation";
                        Class.forName("com.mysql.jdbc.Driver").newInstance();
                        boardConn = DriverManager.getConnection(url, "root", "rootpassword");

                        boardStmt = boardConn.prepareStatement(
                            "SELECT s.schedule_id, s.train_id, tl.line_name, ds.name AS dest_name, ds.city AS dest_city, " +
                            "s.departure_datetime, s.arrival_datetime, tl.base_fare " +
                            "FROM Schedule s " +
                            "JOIN TransitLine tl ON s.transit_line_id = tl.transit_line_id " +
                            "JOIN Station ds ON s.dest_station_id = ds.station_id " +
                            "WHERE s.origin_station_id = ? " +
                            "ORDER BY s.departure_datetime LIMIT 50"
                        );
                        boardStmt.setString(1, boardStationId);
                        boardRs = boardStmt.executeQuery();
                        while (boardRs.next()) {
                            departureBoard.add(new String[] {
                                boardRs.getString("schedule_id"), boardRs.getString("train_id"), boardRs.getString("line_name"),
                                boardRs.getString("dest_name"), boardRs.getString("dest_city"),
                                boardFmt.format(boardRs.getTimestamp("departure_datetime")),
                                boardFmt.format(boardRs.getTimestamp("arrival_datetime")),
                                boardRs.getString("base_fare")
                            });
                        }
                        boardRs.close();
                        boardStmt.close();

                        boardStmt = boardConn.prepareStatement(
                            "SELECT s.schedule_id, s.train_id, tl.line_name, os.name AS origin_name, os.city AS origin_city, " +
                            "s.departure_datetime, s.arrival_datetime, tl.base_fare " +
                            "FROM Schedule s " +
                            "JOIN TransitLine tl ON s.transit_line_id = tl.transit_line_id " +
                            "JOIN Station os ON s.origin_station_id = os.station_id " +
                            "WHERE s.dest_station_id = ? " +
                            "ORDER BY s.departure_datetime LIMIT 50"
                        );
                        boardStmt.setString(1, boardStationId);
                        boardRs = boardStmt.executeQuery();
                        while (boardRs.next()) {
                            arrivalBoard.add(new String[] {
                                boardRs.getString("schedule_id"), boardRs.getString("train_id"), boardRs.getString("line_name"),
                                boardRs.getString("origin_name"), boardRs.getString("origin_city"),
                                boardFmt.format(boardRs.getTimestamp("departure_datetime")),
                                boardFmt.format(boardRs.getTimestamp("arrival_datetime")),
                                boardRs.getString("base_fare")
                            });
                        }
                    } catch (Exception e) {
                        if (empError == null) { empError = "Could not load station board: " + e.getMessage(); }
                    } finally {
                        if (boardRs != null)   try { boardRs.close(); }   catch (Exception e) {}
                        if (boardStmt != null) try { boardStmt.close(); } catch (Exception e) {}
                        if (boardConn != null) try { boardConn.close(); } catch (Exception e) {}
                    }
                }
            %>
            <%
                List<String[]> manifestLineOptions = new ArrayList<String[]>();
                Connection mfConn = null;
                Statement mfStmt = null;
                ResultSet mfRs = null;
                try {
                    String url = "jdbc:mysql://db:3306/train_reservation";
                    Class.forName("com.mysql.jdbc.Driver").newInstance();
                    mfConn = DriverManager.getConnection(url, "root", "rootpassword");
                    mfStmt = mfConn.createStatement();
                    mfRs = mfStmt.executeQuery("SELECT transit_line_id, line_name FROM TransitLine ORDER BY line_name");
                    while (mfRs.next()) {
                        manifestLineOptions.add(new String[] { mfRs.getString("transit_line_id"), mfRs.getString("line_name") });
                    }
                } catch (Exception e) {
                    if (empError == null) { empError = "Could not load transit lines: " + e.getMessage(); }
                } finally {
                    if (mfRs != null)   try { mfRs.close(); }   catch (Exception e) {}
                    if (mfStmt != null) try { mfStmt.close(); } catch (Exception e) {}
                    if (mfConn != null) try { mfConn.close(); } catch (Exception e) {}
                }
            %>
            <section id="page-dashboard" class="page<%= "dashboard".equals(requestedPage) ? " active" : "" %>">
        <div class="content-inner">
          <div class="page-title-row">
            <div>
              <h2 class="page-title">Overview</h2>
              <p class="page-subtitle">Manage inquiries and assist passengers.</p>
            </div>
          </div>

          <% if ("dashboard".equals(requestedPage)) { %>
            <% if (empError != null) { %><div class="staff-alert staff-alert-error"><%= escapeHtml(empError) %></div><% }
               else if (empNotice != null) { %><div class="staff-alert staff-alert-success"><%= escapeHtml(empNotice) %></div><% } %>
          <% } %>

          <div class="card fill">
            <div class="card-body">
              <h3 class="section-title">Train Schedule Search</h3>

              <form method="get" action="employee.jsp">
                <input type="hidden" name="page" value="dashboard">
                <div class="dashboard-search-grid">
                  <div class="field">
                    <label>Origin Station</label>
                    <div class="field-input-wrap">
                      <select class="field-input" name="originStationId" required>
                        <option value="">Choose a station...</option>
                        <% for (String[] st : stationOptions) { %>
                          <option value="<%= st[0] %>" <%= st[0].equals(searchOrigin) ? "selected" : "" %>><%= escapeHtml(st[1]) %>, <%= escapeHtml(st[2]) %></option>
                        <% } %>
                      </select>
                    </div>
                  </div>
                  <div class="field">
                    <label>Destination Station</label>
                    <div class="field-input-wrap">
                      <select class="field-input" name="destStationId" required>
                        <option value="">Choose a station...</option>
                        <% for (String[] st : stationOptions) { %>
                          <option value="<%= st[0] %>" <%= st[0].equals(searchDest) ? "selected" : "" %>><%= escapeHtml(st[1]) %>, <%= escapeHtml(st[2]) %></option>
                        <% } %>
                      </select>
                    </div>
                  </div>
                </div>

                <div class="dashboard-search-grid spaced">
                  <div class="field">
                    <label>Travel Date</label>
                    <div class="field-input-wrap">
                      <input class="field-input" type="date" name="travelDate" value="<%= escapeHtml(searchDate) %>" required>
                    </div>
                  </div>
                  <div class="field" style="justify-content:flex-end;">
                    <button class="btn-primary" style="height:42px;" type="submit">
                      <span class="material-symbols-outlined">search</span>
                      Check Availability
                    </button>
                  </div>
                </div>
              </form>

              <% if (!hasSearch) { %>
              <div class="empty-results">
                <span class="material-symbols-outlined">train</span>
                <p>Enter search criteria above to view available routes for customer inquiries.</p>
              </div>
              <% } else if (searchResults.isEmpty()) { %>
              <div class="empty-results">
                <span class="material-symbols-outlined">event_busy</span>
                <p>No scheduled trains match that origin, destination, and date.</p>
              </div>
              <% } else { %>
              <div class="table-wrap" style="margin-top:16px;">
                <table class="data-table">
                  <thead>
                    <tr><th>Train</th><th>Line</th><th>Departs</th><th>Arrives</th><th class="text-right">Fare</th></tr>
                  </thead>
                  <tbody>
                    <% for (String[] res : searchResults) { %>
                    <tr>
                      <td>#<%= res[1] %></td>
                      <td><%= escapeHtml(res[2]) %></td>
                      <td><%= res[3] %></td>
                      <td><%= res[4] %></td>
                      <td class="text-right">$<%= res[5] %></td>
                    </tr>
                    <% } %>
                  </tbody>
                </table>
              </div>
              <% } %>
            </div>
          </div>

          <div class="card fill" style="margin-top:24px;">
            <div class="card-body">
              <h3 class="section-title">Station Schedule Board</h3>
              <p style="color: var(--on-surface-variant); font-size: 14px; margin-top:-8px; margin-bottom:16px;">List every schedule for one station, both as its origin and as its destination.</p>

              <form method="get" action="employee.jsp">
                <input type="hidden" name="page" value="dashboard">
                <div class="dashboard-search-grid">
                  <div class="field">
                    <label>Station</label>
                    <div class="field-input-wrap">
                      <select class="field-input" name="boardStationId" required>
                        <option value="">Choose a station...</option>
                        <% for (String[] st : stationOptions) { %>
                          <option value="<%= st[0] %>" <%= st[0].equals(boardStationId) ? "selected" : "" %>><%= escapeHtml(st[1]) %>, <%= escapeHtml(st[2]) %></option>
                        <% } %>
                      </select>
                    </div>
                  </div>
                  <div class="field" style="justify-content:flex-end;">
                    <button class="btn-primary" style="height:42px;" type="submit">
                      <span class="material-symbols-outlined">search</span>
                      View Schedules
                    </button>
                  </div>
                </div>
              </form>

              <% if (!hasBoardStation) { %>
              <div class="empty-results">
                <span class="material-symbols-outlined">train</span>
                <p>Choose a station to see every schedule that starts or ends there.</p>
              </div>
              <% } else { %>

              <h4 style="margin-top:20px;">Departures from <%= escapeHtml(boardStationName) %></h4>
              <% if (departureBoard.isEmpty()) { %>
                <div class="empty-results">
                  <span class="material-symbols-outlined">event_busy</span>
                  <p>No scheduled departures from this station.</p>
                </div>
              <% } else { %>
              <div class="table-wrap" style="margin-top:8px;">
                <table class="data-table">
                  <thead><tr><th>Train</th><th>Line</th><th>To</th><th>Departs</th><th>Arrives</th><th class="text-right">Fare</th></tr></thead>
                  <tbody>
                    <% for (String[] d : departureBoard) { %>
                    <tr>
                      <td>#<%= d[1] %></td>
                      <td><%= escapeHtml(d[2]) %></td>
                      <td><%= escapeHtml(d[3]) %>, <%= escapeHtml(d[4]) %></td>
                      <td><%= d[5] %></td>
                      <td><%= d[6] %></td>
                      <td class="text-right">$<%= d[7] %></td>
                    </tr>
                    <% } %>
                  </tbody>
                </table>
              </div>
              <% } %>

              <h4 style="margin-top:20px;">Arrivals at <%= escapeHtml(boardStationName) %></h4>
              <% if (arrivalBoard.isEmpty()) { %>
                <div class="empty-results">
                  <span class="material-symbols-outlined">event_busy</span>
                  <p>No scheduled arrivals at this station.</p>
                </div>
              <% } else { %>
              <div class="table-wrap" style="margin-top:8px;">
                <table class="data-table">
                  <thead><tr><th>Train</th><th>Line</th><th>From</th><th>Departs</th><th>Arrives</th><th class="text-right">Fare</th></tr></thead>
                  <tbody>
                    <% for (String[] a : arrivalBoard) { %>
                    <tr>
                      <td>#<%= a[1] %></td>
                      <td><%= escapeHtml(a[2]) %></td>
                      <td><%= escapeHtml(a[3]) %>, <%= escapeHtml(a[4]) %></td>
                      <td><%= a[5] %></td>
                      <td><%= a[6] %></td>
                      <td class="text-right">$<%= a[7] %></td>
                    </tr>
                    <% } %>
                  </tbody>
                </table>
              </div>
              <% } %>

              <% } %>
            </div>
          </div>

          <section class="card" style="margin-top:24px;">
            <div class="card-body">
              <h3 class="section-title spaced">Manifest Generation</h3>
              <form method="get" action="employee.jsp" class="manifest-tool">
                <input type="hidden" name="page" value="dashboard">
                <div class="field">
                  <label class="field-label-plain" for="transitLine">Select Transit Line</label>
                  <div class="select-wrap">
                    <select class="select-input" id="transitLine" name="manifestLine" required>
                      <option disabled <%= manifestLine == null ? "selected" : "" %> value="">Choose a line...</option>
                      <% for (String[] line : manifestLineOptions) { %>
                        <option value="<%= line[0] %>" <%= line[0].equals(manifestLine) ? "selected" : "" %>><%= escapeHtml(line[1]) %></option>
                      <% } %>
                    </select>
                  </div>
                </div>
                <div class="field">
                  <label class="field-label-plain" for="reportDate">Select Date</label>
                  <input class="date-input" id="reportDate" type="date" name="manifestDate" value="<%= escapeHtml(manifestDate) %>" required>
                </div>
                <div class="field">
                  <button class="btn-primary manifest-submit" type="submit">
                    <span class="material-symbols-outlined" style="font-size:18px;">receipt_long</span>
                    Generate Manifest
                  </button>
                </div>
              </form>
            </div>
          </section>

          <section class="card clip" style="margin-top:24px;">
            <div class="card-header">
              <h3 class="card-title-sm">Passenger Manifest</h3>
              <span class="results-count"><%= hasManifest ? (manifestResults.size() + " result" + (manifestResults.size() == 1 ? "" : "s")) : "No search yet" %></span>
            </div>
            <div class="table-scroll">
              <table class="data-table reports-table">
                <thead>
                  <tr>
                    <th>Customer Name</th>
                    <th>Email Address</th>
                    <th>Reservation ID</th>
                    <th class="text-right">Status</th>
                  </tr>
                </thead>
                <tbody>
                  <% if (!hasManifest) { %>
                  <tr><td colspan="4" style="text-align:center; padding:32px;">Choose a line and date above to generate a manifest.</td></tr>
                  <% } else if (manifestResults.isEmpty()) { %>
                  <tr><td colspan="4" style="text-align:center; padding:32px;">No reservations found for that line and date.</td></tr>
                  <% } else { %>
                    <% for (String[] pax : manifestResults) {
                         boolean paxActive = "active".equals(pax[4]); %>
                  <tr <%= paxActive ? "" : "style=\"background-color:rgba(255,218,214,0.2);\"" %>>
                    <td class="cell-medium"><%= escapeHtml(pax[0]) %> <%= escapeHtml(pax[1]) %></td>
                    <td class="text-muted"><%= pax[2] != null ? escapeHtml(pax[2]) : "&mdash;" %></td>
                    <td class="mono-id">RR-<%= pax[3] %></td>
                    <td class="text-right">
                      <% if (paxActive) { %>
                        <span class="badge badge-subtle"><span class="material-symbols-outlined">check_circle</span> Confirmed</span>
                      <% } else { %>
                        <span class="badge badge-error" style="border:1px solid var(--error-container);"><span class="material-symbols-outlined">cancel</span> Cancelled</span>
                      <% } %>
                    </td>
                  </tr>
                    <% } %>
                  <% } %>
                </tbody>
              </table>
            </div>
          </section>
        </div>
      </section>

            <%
                List<String[]> empLineOptions = new ArrayList<String[]>();
                List<String[]> empScheduleList = new ArrayList<String[]>();
                SimpleDateFormat empDisplayFmt = new SimpleDateFormat("MMM d, h:mm a");
                SimpleDateFormat empInputFmt = new SimpleDateFormat("yyyy-MM-dd'T'HH:mm");

                Connection escConn = null;
                Statement escStmt = null;
                ResultSet escRs = null;
                try {
                    String url = "jdbc:mysql://db:3306/train_reservation";
                    Class.forName("com.mysql.jdbc.Driver").newInstance();
                    escConn = DriverManager.getConnection(url, "root", "rootpassword");
                    escStmt = escConn.createStatement();

                    escRs = escStmt.executeQuery("SELECT transit_line_id, line_name FROM TransitLine ORDER BY line_name");
                    while (escRs.next()) {
                        empLineOptions.add(new String[] { escRs.getString("transit_line_id"), escRs.getString("line_name") });
                    }
                    escRs.close();

                    escRs = escStmt.executeQuery(
                        "SELECT s.schedule_id, tl.line_name, os.name AS origin_name, ds.name AS dest_name, " +
                        "s.departure_datetime, s.arrival_datetime " +
                        "FROM Schedule s " +
                        "JOIN TransitLine tl ON s.transit_line_id = tl.transit_line_id " +
                        "JOIN Station os ON s.origin_station_id = os.station_id " +
                        "JOIN Station ds ON s.dest_station_id = ds.station_id " +
                        "ORDER BY s.departure_datetime DESC LIMIT 50"
                    );
                    while (escRs.next()) {
                        empScheduleList.add(new String[] {
                            escRs.getString("schedule_id"), escRs.getString("line_name"),
                            escRs.getString("origin_name"), escRs.getString("dest_name"),
                            empDisplayFmt.format(escRs.getTimestamp("departure_datetime")),
                            empDisplayFmt.format(escRs.getTimestamp("arrival_datetime")),
                            empInputFmt.format(escRs.getTimestamp("departure_datetime")),
                            empInputFmt.format(escRs.getTimestamp("arrival_datetime"))
                        });
                    }
                } catch (Exception e) {
                    if (empError == null) { empError = "Could not load schedules: " + e.getMessage(); }
                } finally {
                    if (escRs != null)   try { escRs.close(); }   catch (Exception e) {}
                    if (escStmt != null) try { escStmt.close(); } catch (Exception e) {}
                    if (escConn != null) try { escConn.close(); } catch (Exception e) {}
                }
            %>
            <%
                String stopScheduleId = request.getParameter("stopScheduleId");
                boolean hasStopSchedule = stopScheduleId != null && stopScheduleId.length() > 0;
                List<String[]> stopScheduleOptions = new ArrayList<String[]>();
                List<String[]> stopsForSchedule = new ArrayList<String[]>();

                Connection stopConn = null;
                Statement stopStmt = null;
                PreparedStatement stopPstmt = null;
                ResultSet stopRs = null;
                SimpleDateFormat stopListFmt = new SimpleDateFormat("MMM d, yyyy h:mm a");
                try {
                    String url = "jdbc:mysql://db:3306/train_reservation";
                    Class.forName("com.mysql.jdbc.Driver").newInstance();
                    stopConn = DriverManager.getConnection(url, "root", "rootpassword");
                    stopStmt = stopConn.createStatement();

                    stopRs = stopStmt.executeQuery(
                        "SELECT s.schedule_id, tl.line_name, os.name AS origin_name, ds.name AS dest_name, s.departure_datetime " +
                        "FROM Schedule s " +
                        "JOIN TransitLine tl ON s.transit_line_id = tl.transit_line_id " +
                        "JOIN Station os ON s.origin_station_id = os.station_id " +
                        "JOIN Station ds ON s.dest_station_id = ds.station_id " +
                        "ORDER BY s.departure_datetime DESC LIMIT 100"
                    );
                    while (stopRs.next()) {
                        String label = stopRs.getString("line_name") + ": " + stopRs.getString("origin_name")
                            + " " + "\u2192" + " " + stopRs.getString("dest_name")
                            + " (" + stopListFmt.format(stopRs.getTimestamp("departure_datetime")) + ")";
                        stopScheduleOptions.add(new String[] { stopRs.getString("schedule_id"), label });
                    }
                    stopRs.close();

                    if (hasStopSchedule) {
                        stopPstmt = stopConn.prepareStatement(
                            "SELECT st.station_id, sta.name AS station_name, sta.city AS station_city, st.stop_order, " +
                            "st.arrival_datetime, st.departure_datetime " +
                            "FROM Stop st " +
                            "JOIN Station sta ON st.station_id = sta.station_id " +
                            "WHERE st.schedule_id = ? " +
                            "ORDER BY st.stop_order"
                        );
                        stopPstmt.setString(1, stopScheduleId);
                        stopRs = stopPstmt.executeQuery();
                        while (stopRs.next()) {
                            Timestamp stopArrTs = stopRs.getTimestamp("arrival_datetime");
                            Timestamp stopDepTs = stopRs.getTimestamp("departure_datetime");
                            stopsForSchedule.add(new String[] {
                                stopRs.getString("station_id"),
                                stopRs.getString("station_name") + ", " + stopRs.getString("station_city"),
                                stopRs.getString("stop_order"),
                                stopArrTs == null ? "\u2014" : stopListFmt.format(stopArrTs),
                                stopDepTs == null ? "\u2014" : stopListFmt.format(stopDepTs)
                            });
                        }
                        stopRs.close();
                        stopPstmt.close();
                    }
                } catch (Exception e) {
                    if (empError == null) { empError = "Could not load stops: " + e.getMessage(); }
                } finally {
                    if (stopRs != null)    try { stopRs.close(); }    catch (Exception e) {}
                    if (stopPstmt != null) try { stopPstmt.close(); } catch (Exception e) {}
                    if (stopStmt != null)  try { stopStmt.close(); }  catch (Exception e) {}
                    if (stopConn != null)  try { stopConn.close(); }  catch (Exception e) {}
                }
            %>
            <section id="page-schedules" class="page<%= "schedules".equals(requestedPage) ? " active" : "" %>">
        <div class="content-inner">
          <div class="page-title-row">
            <div>
              <h2 class="page-title">Manage Schedules</h2>
              <p class="page-subtitle">View and modify active train lines and timetables.</p>
            </div>
            <div style="display:flex; gap:var(--space-sm);">
              <button class="btn-primary" type="button" onclick="togglePanel('addSchedulePanel')"><span class="material-symbols-outlined">add</span> New Schedule</button>
            </div>
          </div>

          <% if ("schedules".equals(requestedPage)) { %>
            <% if (empError != null) { %><div class="staff-alert staff-alert-error"><%= escapeHtml(empError) %></div><% }
               else if (empNotice != null) { %><div class="staff-alert staff-alert-success"><%= escapeHtml(empNotice) %></div><% } %>
          <% } %>

          <div class="card" id="addSchedulePanel" style="display:none; margin-bottom:var(--space-lg);">
            <div class="card-body">
              <h3 class="section-title">New Schedule</h3>
              <p class="text-muted" style="margin-bottom:8px;">Origin and destination come from the line. Unknown train IDs are created automatically.</p>
              <form method="post" action="employee.jsp" class="staff-form-grid">
                <input type="hidden" name="formAction" value="addSchedule">
                <div class="field"><label>Train ID (1000-9999)</label><input class="field-input" type="number" min="1000" max="9999" name="trainId" required></div>
                <div class="field">
                  <label>Transit Line</label>
                  <select class="field-input" name="transitLineId" required>
                    <option value="">Choose a line...</option>
                    <% for (String[] line : empLineOptions) { %>
                      <option value="<%= line[0] %>"><%= escapeHtml(line[1]) %></option>
                    <% } %>
                  </select>
                </div>
                <div class="field"><label>Departure</label><input class="field-input" type="datetime-local" name="departure" required></div>
                <div class="field"><label>Arrival</label><input class="field-input" type="datetime-local" name="arrival" required></div>
                <div class="field" style="justify-content:flex-end; flex-direction:row; gap:8px;">
                  <button type="submit" class="btn-primary">Save</button>
                  <button type="button" class="btn-outline" onclick="togglePanel('addSchedulePanel')">Cancel</button>
                </div>
              </form>
            </div>
          </div>

          <div class="card clip">
            <div class="table-scroll">
              <table class="data-table schedules-table">
                <thead>
                  <tr>
                    <th>Train Line</th>
                    <th>Route</th>
                    <th>Departure</th>
                    <th>Arrival</th>
                    <th class="text-right">Actions</th>
                  </tr>
                </thead>
                <tbody>
                  <% if (empScheduleList.isEmpty()) { %>
                  <tr><td colspan="5" style="text-align:center; padding:32px;">No schedules yet. Use "New Schedule" to create one.</td></tr>
                  <% } %>
                  <% int escIdx = 0;
                     for (String[] sc : empScheduleList) { %>
                  <tr>
                    <td><span class="status-dot dot-primary"></span> <%= escapeHtml(sc[1]) %></td>
                    <td><%= escapeHtml(sc[2]) %> &rarr; <%= escapeHtml(sc[3]) %></td>
                    <td><%= sc[4] %></td>
                    <td><%= sc[5] %></td>
                    <td class="text-right">
                      <button class="table-action-btn" title="Edit" type="button" onclick="togglePanel('escEdit-<%= escIdx %>')"><span class="material-symbols-outlined icon-20">edit</span></button>
                      <form method="post" action="employee.jsp" style="display:inline;" onsubmit="return confirm('Remove this schedule?');">
                        <input type="hidden" name="formAction" value="deleteSchedule">
                        <input type="hidden" name="scheduleId" value="<%= sc[0] %>">
                        <button class="table-action-btn danger" title="Delete" type="submit"><span class="material-symbols-outlined icon-20">delete</span></button>
                      </form>
                    </td>
                  </tr>
                  <tr id="escEdit-<%= escIdx %>" style="display:none;">
                    <td colspan="5">
                      <form method="post" action="employee.jsp" class="staff-form-grid">
                        <input type="hidden" name="formAction" value="editSchedule">
                        <input type="hidden" name="scheduleId" value="<%= sc[0] %>">
                        <div class="field"><label>Departure</label><input class="field-input" type="datetime-local" name="departure" value="<%= sc[6] %>" required></div>
                        <div class="field"><label>Arrival</label><input class="field-input" type="datetime-local" name="arrival" value="<%= sc[7] %>" required></div>
                        <div class="field" style="justify-content:flex-end; flex-direction:row; gap:8px;">
                          <button type="submit" class="btn-primary">Save</button>
                          <button type="button" class="btn-outline" onclick="togglePanel('escEdit-<%= escIdx %>')">Cancel</button>
                        </div>
                      </form>
                    </td>
                  </tr>
                  <% escIdx++; } %>
                </tbody>
              </table>
            </div>

            <div class="pagination-footer">
              <span><%= empScheduleList.size() %> schedule<%= empScheduleList.size() == 1 ? "" : "s" %> (most recent 50)</span>
            </div>
          </div>

          <div class="card clip" style="margin-top:var(--space-lg);">
            <div class="card-body">
              <h3 class="section-title">Manage Stops</h3>
              <p class="text-muted" style="margin-top:-8px; margin-bottom:16px;">Pick a schedule to view, add, or remove the stations it stops at, in order.</p>
              <form method="get" action="employee.jsp" style="display:flex; flex-wrap:wrap; gap:var(--space-sm); align-items:flex-end;">
                <input type="hidden" name="page" value="schedules">
                <div class="field" style="flex:1 1 280px;">
                  <label>Schedule</label>
                  <select class="field-input" name="stopScheduleId" required>
                    <option value="">Select Schedule</option>
                    <% for (String[] sso : stopScheduleOptions) { %>
                      <option value="<%= sso[0] %>" <%= sso[0].equals(stopScheduleId) ? "selected" : "" %>><%= escapeHtml(sso[1]) %></option>
                    <% } %>
                  </select>
                </div>
                <button class="btn-primary" type="submit" style="height:42px;">Load Stops</button>
              </form>
            </div>

            <% if (hasStopSchedule) { %>
            <div class="table-scroll">
              <table class="data-table schedules-table">
                <thead>
                  <tr><th>Order</th><th>Station</th><th>Arrival</th><th>Departure</th><th class="text-right">Actions</th></tr>
                </thead>
                <tbody>
                  <% if (stopsForSchedule.isEmpty()) { %>
                  <tr><td colspan="5" style="text-align:center; padding:32px;">No stops added for this schedule yet. Add the origin, each intermediate stop, and the destination below, in order.</td></tr>
                  <% } else { for (String[] sfs : stopsForSchedule) { %>
                  <tr>
                    <td><%= sfs[2] %></td>
                    <td><%= escapeHtml(sfs[1]) %></td>
                    <td><%= sfs[3] %></td>
                    <td><%= sfs[4] %></td>
                    <td class="text-right">
                      <form method="post" action="employee.jsp" style="display:inline;" onsubmit="return confirm('Remove this stop?');">
                        <input type="hidden" name="formAction" value="deleteStop">
                        <input type="hidden" name="stopScheduleId" value="<%= stopScheduleId %>">
                        <input type="hidden" name="stopStationId" value="<%= sfs[0] %>">
                        <button class="table-action-btn danger" type="submit" title="Remove stop"><span class="material-symbols-outlined icon-20">delete</span></button>
                      </form>
                    </td>
                  </tr>
                  <% } } %>
                </tbody>
              </table>
            </div>

            <div class="card-body" style="border-top:1px solid var(--tertiary-fixed);">
              <form method="post" action="employee.jsp" class="staff-form-grid">
                <input type="hidden" name="formAction" value="addStop">
                <input type="hidden" name="stopScheduleId" value="<%= stopScheduleId %>">
                <div class="field">
                  <label>Station</label>
                  <select class="field-input" name="stopStationId" required>
                    <option value="">Choose a station...</option>
                    <% for (String[] st : stationOptions) { %>
                      <option value="<%= st[0] %>"><%= escapeHtml(st[1]) %>, <%= escapeHtml(st[2]) %></option>
                    <% } %>
                  </select>
                </div>
                <div class="field"><label>Stop Order</label><input class="field-input" type="number" name="stopOrder" min="1" required></div>
                <div class="field"><label>Arrival</label><input class="field-input" type="datetime-local" name="stopArrival"></div>
                <div class="field"><label>Departure</label><input class="field-input" type="datetime-local" name="stopDeparture"></div>
                <div class="field" style="justify-content:flex-end; flex-direction:row; gap:8px;">
                  <button class="btn-primary" type="submit">Add Stop</button>
                </div>
              </form>
              <p class="text-muted" style="margin-top:var(--space-sm); margin-bottom:0; font-size:13px;">
                Add every stop in travel order, starting with the origin (order 1, departure only) through the destination (arrival only). Fares shown to customers are split evenly across the segments between stops.
              </p>
            </div>
            <% } %>
          </div>
        </div>
      </section>

            <%
              List<String[]> inquiryList = new ArrayList<String[]>();
              SimpleDateFormat inquiryFmt = new SimpleDateFormat("MMM d, h:mm a");
              Connection inqConn = null;
              Statement inqStmt = null;
              ResultSet inqRs = null;
              try {
                String url = "jdbc:mysql://db:3306/train_reservation";
                Class.forName("com.mysql.jdbc.Driver").newInstance();
                inqConn = DriverManager.getConnection(url, "root", "rootpassword");
                inqStmt = inqConn.createStatement();
                inqRs = inqStmt.executeQuery(
                  "SELECT q.question_id, u.firstname, u.lastname, q.question_text, q.asked_at " +
                  "FROM Question q JOIN User u ON q.customer_username = u.username " +
                  "WHERE q.answer_text IS NULL ORDER BY q.asked_at ASC LIMIT 20"
                );
                while (inqRs.next()) {
                  inquiryList.add(new String[] {
                    inqRs.getString("question_id"), inqRs.getString("firstname"), inqRs.getString("lastname"),
                    inqRs.getString("question_text"), inquiryFmt.format(inqRs.getTimestamp("asked_at"))
                  });
                }
              } catch (Exception e) {
                if (empError == null) { empError = "Could not load inquiries: " + e.getMessage(); }
              } finally {
                if (inqRs != null)   try { inqRs.close(); }   catch (Exception e) {}
                if (inqStmt != null) try { inqStmt.close(); } catch (Exception e) {}
                if (inqConn != null) try { inqConn.close(); } catch (Exception e) {}
              }
            %>
            <section id="page-support" class="page<%= "support".equals(requestedPage) ? " active" : "" %>">
        <div class="content-inner">
          <div class="page-title-row" style="align-items:flex-end;">
            <div>
              <h2 class="page-title fixed-lg">Support Center</h2>
              <p class="page-subtitle">Manage customer questions and published FAQ content separately.</p>
            </div>
          </div>

          <% if ("support".equals(requestedPage)) { %>
            <% if (empError != null) { %><div class="staff-alert staff-alert-error"><%= escapeHtml(empError) %></div><% }
               else if (empNotice != null) { %><div class="staff-alert staff-alert-success"><%= escapeHtml(empNotice) %></div><% } %>
          <% } %>

          <div class="card clip">
            <div class="card-header">
              <h3>Active Inquiries</h3>
            </div>
            <div class="table-scroll">
              <table class="data-table support-table">
                <thead>
                  <tr>
                    <th>ID</th>
                    <th>Customer</th>
                    <th>Subject</th>
                    <th>Status</th>
                    <th>Asked</th>
                    <th class="text-right">Action</th>
                  </tr>
                </thead>
                <tbody>
                  <% if (inquiryList.isEmpty()) { %>
                  <tr><td colspan="6" style="text-align:center; padding:32px;">No open inquiries right now.</td></tr>
                  <% } %>
                  <% int inqIdx = 0;
                     for (String[] inq : inquiryList) { %>
                  <tr>
                    <td class="cell-strong">#<%= inq[0] %></td>
                    <td><%= escapeHtml(inq[1]) %> <%= escapeHtml(inq[2]) %></td>
                    <td><%= escapeHtml(inq[3]) %></td>
                    <td><span class="badge badge-neutral">Open</span></td>
                    <td class="text-secondary-color"><%= inq[4] %></td>
                    <td class="text-right"><button class="btn-link" type="button" onclick="togglePanel('inqReply-<%= inqIdx %>')">Reply</button></td>
                  </tr>
                  <tr id="inqReply-<%= inqIdx %>" style="display:none;">
                    <td colspan="6">
                      <form method="post" action="employee.jsp" class="staff-form-grid">
                        <input type="hidden" name="formAction" value="replyInquiry">
                        <input type="hidden" name="questionId" value="<%= inq[0] %>">
                        <div class="field" style="grid-column:1/-1;">
                          <label>Reply to <%= escapeHtml(inq[1]) %> <%= escapeHtml(inq[2]) %></label>
                          <textarea class="field-input" name="answerText" rows="3" style="height:auto; resize:vertical;" required></textarea>
                        </div>
                        <div class="field" style="justify-content:flex-end; flex-direction:row; gap:8px;">
                          <button type="submit" class="btn-primary">Send Reply</button>
                          <button type="button" class="btn-outline" onclick="togglePanel('inqReply-<%= inqIdx %>')">Cancel</button>
                        </div>
                      </form>
                    </td>
                  </tr>
                  <% inqIdx++; } %>
                </tbody>
              </table>
            </div>
          </div>
        </div>
      </section>

            <%
                List<String[]> faqList = new ArrayList<String[]>();
                SimpleDateFormat faqDateFmt = new SimpleDateFormat("MMM d, yyyy");
                Connection faqConn = null;
                Statement faqStmt = null;
                ResultSet faqRs = null;
                try {
                    String url = "jdbc:mysql://db:3306/train_reservation";
                    Class.forName("com.mysql.jdbc.Driver").newInstance();
                    faqConn = DriverManager.getConnection(url, "root", "rootpassword");
                    faqStmt = faqConn.createStatement();
                    faqRs = faqStmt.executeQuery("SELECT faq_id, question_text, answer_text, asked_at FROM FAQ ORDER BY asked_at DESC LIMIT 30");
                    while (faqRs.next()) {
                        faqList.add(new String[] {
                            faqRs.getString("faq_id"), faqRs.getString("question_text"), faqRs.getString("answer_text"),
                            faqDateFmt.format(faqRs.getTimestamp("asked_at"))
                        });
                    }
                } catch (Exception e) {
                    if (empError == null) { empError = "Could not load FAQs: " + e.getMessage(); }
                } finally {
                    if (faqRs != null)   try { faqRs.close(); }   catch (Exception e) {}
                    if (faqStmt != null) try { faqStmt.close(); } catch (Exception e) {}
                    if (faqConn != null) try { faqConn.close(); } catch (Exception e) {}
                }
            %>
            <section id="page-faq" class="page<%= "faq".equals(requestedPage) ? " active" : "" %>">
        <div class="content-inner">
          <div class="page-title-row" style="align-items:flex-end;">
            <div>
              <h2 class="page-title fixed-lg">FAQ Management</h2>
              <p class="page-subtitle">Publish answers without tying them to a customer record.</p>
            </div>
          </div>

          <% if ("faq".equals(requestedPage)) { %>
            <% if (empError != null) { %><div class="staff-alert staff-alert-error"><%= escapeHtml(empError) %></div><% }
               else if (empNotice != null) { %><div class="staff-alert staff-alert-success"><%= escapeHtml(empNotice) %></div><% } %>
          <% } %>

          <div class="card" id="addFaqPanel" style="margin-bottom:var(--space-lg); display:none;">
            <div class="card-body">
              <h3 class="section-title">Add New FAQ</h3>
              <form method="post" action="employee.jsp" class="staff-form-grid">
                <input type="hidden" name="formAction" value="addFaq">
                <div class="field" style="grid-column:1/-1;">
                  <label>Question</label>
                  <textarea class="field-input" name="questionText" rows="2" style="height:auto; resize:vertical;" required></textarea>
                </div>
                <div class="field" style="grid-column:1/-1;">
                  <label>Answer</label>
                  <textarea class="field-input" name="answerText" rows="3" style="height:auto; resize:vertical;" required></textarea>
                </div>
                <div class="field" style="justify-content:flex-end; flex-direction:row; gap:8px; grid-column:1/-1;">
                  <button type="submit" class="btn-primary">Save FAQ</button>
                  <button type="button" class="btn-outline" onclick="togglePanel('addFaqPanel')">Cancel</button>
                </div>
              </form>
            </div>
          </div>

          <div class="card clip">
            <div class="card-header">
              <h3>Published FAQs</h3>
              <button class="btn-outline" type="button" onclick="togglePanel('addFaqPanel')">Add FAQ</button>
            </div>
            <div class="table-scroll">
              <table class="data-table support-table">
                <thead>
                  <tr>
                    <th>Question</th>
                    <th>Answer</th>
                    <th>Updated</th>
                    <th class="text-right">Action</th>
                  </tr>
                </thead>
                <tbody>
                  <% if (faqList.isEmpty()) { %>
                  <tr><td colspan="4" style="text-align:center; padding:32px;">No FAQs published yet.</td></tr>
                  <% } %>
                  <% int faqIdx = 0;
                     for (String[] faq : faqList) { %>
                  <tr>
                    <td><%= escapeHtml(faq[1]) %></td>
                    <td><%= escapeHtml(faq[2]) %></td>
                    <td class="text-secondary-color"><%= faq[3] %></td>
                    <td class="text-right"><button class="btn-link" type="button" onclick="togglePanel('faqEdit-<%= faqIdx %>')">Edit</button></td>
                  </tr>
                  <tr id="faqEdit-<%= faqIdx %>" style="display:none;">
                    <td colspan="4">
                      <form method="post" action="employee.jsp" class="staff-form-grid">
                        <input type="hidden" name="formAction" value="editFaq">
                        <input type="hidden" name="faqId" value="<%= faq[0] %>">
                        <div class="field" style="grid-column:1/-1;">
                          <label>Answer to <%= escapeHtml(faq[1]) %></label>
                          <textarea class="field-input" name="answerText" rows="3" style="height:auto; resize:vertical;" required><%= escapeHtml(faq[2]) %></textarea>
                        </div>
                        <div class="field" style="justify-content:flex-end; flex-direction:row; gap:8px; grid-column:1/-1;">
                          <button type="submit" class="btn-primary">Save Changes</button>
                          <button type="button" class="btn-outline" onclick="togglePanel('faqEdit-<%= faqIdx %>')">Cancel</button>
                        </div>
                      </form>
                      <div style="display:flex; justify-content:flex-end; margin-top:8px;">
                        <form method="post" action="employee.jsp" style="display:inline;" onsubmit="return confirm('Remove this FAQ?');">
                          <input type="hidden" name="formAction" value="deleteFaq">
                          <input type="hidden" name="faqId" value="<%= faq[0] %>">
                          <button type="submit" class="btn-outline">Delete FAQ</button>
                        </form>
                      </div>
                    </td>
                  </tr>
                  <% faqIdx++; } %>
                </tbody>
              </table>
            </div>
          </div>
        </div>
      </section>

            <%
                List<String[]> stationList = new ArrayList<String[]>();
                Connection stationConn = null;
                Statement stationStmt = null;
                ResultSet stationRs = null;
                try {
                    String url = "jdbc:mysql://db:3306/train_reservation";
                    Class.forName("com.mysql.jdbc.Driver").newInstance();
                    stationConn = DriverManager.getConnection(url, "root", "rootpassword");
                    stationStmt = stationConn.createStatement();
                    stationRs = stationStmt.executeQuery("SELECT station_id, name, city, state FROM Station ORDER BY name, city");
                    while (stationRs.next()) {
                        stationList.add(new String[] {
                            stationRs.getString("station_id"), stationRs.getString("name"),
                            stationRs.getString("city"), stationRs.getString("state")
                        });
                    }
                } catch (Exception e) {
                    if (empError == null) { empError = "Could not load stations: " + e.getMessage(); }
                } finally {
                    if (stationRs != null)   try { stationRs.close(); }   catch (Exception e) {}
                    if (stationStmt != null) try { stationStmt.close(); } catch (Exception e) {}
                    if (stationConn != null) try { stationConn.close(); } catch (Exception e) {}
                }
            %>
            <section id="page-stations" class="page<%= "stations".equals(requestedPage) ? " active" : "" %>">
        <div class="content-inner">
          <div class="page-title-row" style="align-items:flex-end;">
            <div>
              <h2 class="page-title fixed-lg">Station Management</h2>
              <p class="page-subtitle">Add new stations or remove unused ones from the network.</p>
            </div>
          </div>

          <% if ("stations".equals(requestedPage)) { %>
            <% if (empError != null) { %><div class="staff-alert staff-alert-error"><%= escapeHtml(empError) %></div><% }
               else if (empNotice != null) { %><div class="staff-alert staff-alert-success"><%= escapeHtml(empNotice) %></div><% } %>
          <% } %>

          <div class="card" id="addStationPanel" style="margin-bottom:var(--space-lg); display:none;">
            <div class="card-body">
              <h3 class="section-title">Add New Station</h3>
              <form method="post" action="employee.jsp" class="staff-form-grid">
                <input type="hidden" name="formAction" value="addStation">
                <div class="field"><label>Station Name</label><input class="field-input" type="text" name="stationName" required></div>
                <div class="field"><label>City</label><input class="field-input" type="text" name="stationCity" required></div>
                <div class="field"><label>State</label><input class="field-input" type="text" name="stationState" required></div>
                <div class="field" style="justify-content:flex-end; flex-direction:row; gap:8px;">
                  <button type="submit" class="btn-primary">Save Station</button>
                  <button type="button" class="btn-outline" onclick="togglePanel('addStationPanel')">Cancel</button>
                </div>
              </form>
            </div>
          </div>

          <div class="card clip">
            <div class="card-header">
              <h3>Stations</h3>
              <button class="btn-outline" type="button" onclick="togglePanel('addStationPanel')">Add Station</button>
            </div>
            <div class="table-scroll">
              <table class="data-table support-table">
                <thead>
                  <tr>
                    <th>Name</th>
                    <th>City</th>
                    <th>State</th>
                    <th class="text-right">Action</th>
                  </tr>
                </thead>
                <tbody>
                  <% if (stationList.isEmpty()) { %>
                  <tr><td colspan="4" style="text-align:center; padding:32px;">No stations found.</td></tr>
                  <% } %>
                  <% for (String[] station : stationList) { %>
                  <tr>
                    <td><%= escapeHtml(station[1]) %></td>
                    <td><%= escapeHtml(station[2]) %></td>
                    <td><%= escapeHtml(station[3]) %></td>
                    <td class="text-right">
                      <form method="post" action="employee.jsp" style="display:inline;" onsubmit="return confirm('Remove this station? This will fail if the station is still used by lines, schedules, or reservations.');">
                        <input type="hidden" name="formAction" value="deleteStation">
                        <input type="hidden" name="stationId" value="<%= station[0] %>">
                        <button type="submit" class="btn-link">Delete</button>
                      </form>
                    </td>
                  </tr>
                  <% } %>
                </tbody>
              </table>
            </div>
          </div>
        </div>
      </section>

            <%
                List<String[]> lineList = new ArrayList<String[]>();
                Connection tlConn = null;
                Statement tlStmt = null;
                ResultSet tlRs = null;
                try {
                    String url = "jdbc:mysql://db:3306/train_reservation";
                    Class.forName("com.mysql.jdbc.Driver").newInstance();
                    tlConn = DriverManager.getConnection(url, "root", "rootpassword");
                    tlStmt = tlConn.createStatement();
                    tlRs = tlStmt.executeQuery(
                        "SELECT tl.transit_line_id, tl.line_name, tl.base_fare, " +
                        "os.name AS origin_name, os.city AS origin_city, " +
                        "ds.name AS dest_name, ds.city AS dest_city " +
                        "FROM TransitLine tl " +
                        "JOIN Station os ON tl.origin_station_id = os.station_id " +
                        "JOIN Station ds ON tl.dest_station_id = ds.station_id " +
                        "ORDER BY tl.line_name"
                    );
                    while (tlRs.next()) {
                        lineList.add(new String[] {
                            tlRs.getString("transit_line_id"), tlRs.getString("line_name"), tlRs.getString("base_fare"),
                            tlRs.getString("origin_name"), tlRs.getString("origin_city"),
                            tlRs.getString("dest_name"), tlRs.getString("dest_city")
                        });
                    }
                } catch (Exception e) {
                    if (empError == null) { empError = "Could not load transit lines: " + e.getMessage(); }
                } finally {
                    if (tlRs != null)   try { tlRs.close(); }   catch (Exception e) {}
                    if (tlStmt != null) try { tlStmt.close(); } catch (Exception e) {}
                    if (tlConn != null) try { tlConn.close(); } catch (Exception e) {}
                }
            %>
            <section id="page-transit-lines" class="page<%= "transit-lines".equals(requestedPage) ? " active" : "" %>">
        <div class="content-inner">
          <div class="page-title-row">
            <div>
              <h2 class="page-title">Transit Lines</h2>
              <p class="page-subtitle">Manage railway corridors that connect stations across the network.</p>
            </div>
            <div style="display:flex; gap:var(--space-sm);">
              <button class="btn-primary" type="button" onclick="togglePanel('addLinePanel')"><span class="material-symbols-outlined">add</span> New Line</button>
            </div>
          </div>

          <% if ("transit-lines".equals(requestedPage)) { %>
            <% if (empError != null) { %><div class="staff-alert staff-alert-error"><%= escapeHtml(empError) %></div><% }
               else if (empNotice != null) { %><div class="staff-alert staff-alert-success"><%= escapeHtml(empNotice) %></div><% } %>
          <% } %>

          <div class="card" id="addLinePanel" style="display:none; margin-bottom:var(--space-lg);">
            <div class="card-body">
              <h3 class="section-title">New Transit Line</h3>
              <form method="post" action="employee.jsp" class="staff-form-grid">
                <input type="hidden" name="formAction" value="addLine">
                <div class="field"><label>Line Name</label><input class="field-input" type="text" name="lineName" required></div>
                <div class="field"><label>Base Fare ($)</label><input class="field-input" type="number" step="0.01" min="0" name="baseFare" required></div>
                <div class="field">
                  <label>Origin Station</label>
                  <select class="field-input" name="originStationId" required>
                    <option value="">Choose a station...</option>
                    <% for (String[] st : stationOptions) { %>
                      <option value="<%= st[0] %>"><%= escapeHtml(st[1]) %>, <%= escapeHtml(st[2]) %></option>
                    <% } %>
                  </select>
                </div>
                <div class="field">
                  <label>Destination Station</label>
                  <select class="field-input" name="destStationId" required>
                    <option value="">Choose a station...</option>
                    <% for (String[] st : stationOptions) { %>
                      <option value="<%= st[0] %>"><%= escapeHtml(st[1]) %>, <%= escapeHtml(st[2]) %></option>
                    <% } %>
                  </select>
                </div>
                <div class="field" style="justify-content:flex-end; flex-direction:row; gap:8px;">
                  <button type="submit" class="btn-primary">Save Line</button>
                  <button type="button" class="btn-outline" onclick="togglePanel('addLinePanel')">Cancel</button>
                </div>
              </form>
            </div>
          </div>

          <div class="card clip">
            <div class="table-scroll">
              <table class="data-table schedules-table">
                <thead>
                  <tr>
                    <th>Line Name</th>
                    <th>Route</th>
                    <th>Base Fare</th>
                    <th class="text-right">Actions</th>
                  </tr>
                </thead>
                <tbody>
                  <% if (lineList.isEmpty()) { %>
                  <tr><td colspan="4" style="text-align:center; padding:32px;">No transit lines yet. Use "New Line" to create one.</td></tr>
                  <% } %>
                  <% int lineIdx = 0;
                     for (String[] line : lineList) { %>
                  <tr>
                    <td><span class="status-dot dot-primary"></span> <%= escapeHtml(line[1]) %></td>
                    <td><%= escapeHtml(line[3]) %>, <%= escapeHtml(line[4]) %> &rarr; <%= escapeHtml(line[5]) %>, <%= escapeHtml(line[6]) %></td>
                    <td>$<%= line[2] %></td>
                    <td class="text-right">
                      <button class="table-action-btn" title="Edit" type="button" onclick="togglePanel('lineEdit-<%= lineIdx %>')"><span class="material-symbols-outlined icon-20">edit</span></button>
                      <form method="post" action="employee.jsp" style="display:inline;" onsubmit="return confirm('Remove this transit line?');">
                        <input type="hidden" name="formAction" value="deleteLine">
                        <input type="hidden" name="transitLineId" value="<%= line[0] %>">
                        <button class="table-action-btn danger" title="Delete" type="submit"><span class="material-symbols-outlined icon-20">delete</span></button>
                      </form>
                    </td>
                  </tr>
                  <tr id="lineEdit-<%= lineIdx %>" style="display:none;">
                    <td colspan="4">
                      <form method="post" action="employee.jsp" class="staff-form-grid">
                        <input type="hidden" name="formAction" value="editLine">
                        <input type="hidden" name="transitLineId" value="<%= line[0] %>">
                        <div class="field"><label>Line Name</label><input class="field-input" type="text" name="lineName" value="<%= escapeHtml(line[1]) %>" required></div>
                        <div class="field"><label>Base Fare ($)</label><input class="field-input" type="number" step="0.01" min="0" name="baseFare" value="<%= line[2] %>" required></div>
                        <div class="field" style="justify-content:flex-end; flex-direction:row; gap:8px;">
                          <button type="submit" class="btn-primary">Save</button>
                          <button type="button" class="btn-outline" onclick="togglePanel('lineEdit-<%= lineIdx %>')">Cancel</button>
                        </div>
                      </form>
                    </td>
                  </tr>
                  <% lineIdx++; } %>
                </tbody>
              </table>
            </div>
            <div class="pagination-footer">
              <span><%= lineList.size() %> transit line<%= lineList.size() == 1 ? "" : "s" %></span>
            </div>
          </div>
        </div>
      </section>

    </div>
  </div>
</div>

<script>
(function () {
  var navLinks = document.querySelectorAll('.side-nav-link[data-page]');
  var pages = document.querySelectorAll('.page');
  var titles = {
    dashboard: 'Dashboard - Reserva Rail',
    schedules: 'Schedules - Reserva Rail',
    support: 'Support Center - Reserva Rail',
    faq: 'FAQ Management - Reserva Rail',
    stations: 'Station Management - Reserva Rail',
    'transit-lines': 'Transit Lines - Reserva Rail'
  };
  var sideNav = document.getElementById('sideNav');
  var backdrop = document.getElementById('sideNavBackdrop');

  function showPage(name) {
    pages.forEach(function (p) { p.classList.toggle('active', p.id === 'page-' + name); });
    navLinks.forEach(function (l) { l.classList.toggle('active', l.dataset.page === name); });
    if (titles[name]) { document.title = titles[name]; }
    document.querySelector('.content-wrap').scrollTop = 0;
    closeDrawer();
  }

  function openDrawer() { sideNav.classList.add('open'); backdrop.classList.add('open'); }
  function closeDrawer() { sideNav.classList.remove('open'); backdrop.classList.remove('open'); }

  navLinks.forEach(function (link) {
    link.addEventListener('click', function (e) {
      e.preventDefault();
      showPage(link.dataset.page);
    });
  });

  document.getElementById('menuToggle').addEventListener('click', openDrawer);
  backdrop.addEventListener('click', closeDrawer);
})();

function togglePanel(id) {
  var el = document.getElementById(id);
  if (!el) return;
  var isRow = el.tagName === 'TR';
  var hiddenValue = 'none';
  var visibleValue = isRow ? 'table-row' : 'block';
  el.style.display = (el.style.display === hiddenValue) ? visibleValue : hiddenValue;
}
</script>

</body>
</html>
