<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<% request.setAttribute("reservaCurrentPage", "admin.jsp"); %>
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
%>
<%
    String formAction = request.getParameter("formAction");
    String adminNotice = null;
    String adminError = null;
    String returnSection = "dashboard";
    String returnExtraParams = "";

    if ("POST".equalsIgnoreCase(request.getMethod()) && formAction != null) {

        Connection conn = null;
        PreparedStatement stmt = null;

        try {
            Class.forName("com.mysql.jdbc.Driver").newInstance();
            String url = "jdbc:mysql://db:3306/train_reservation";
            conn = DriverManager.getConnection(url, "root", "rootpassword");

            if ("addStaff".equals(formAction)) {
                returnSection = "staff";
                String sql = "INSERT INTO User (username, password, firstname, lastname, email, ssn, type) VALUES (?, ?, ?, ?, ?, ?, 'e')";
                stmt = conn.prepareStatement(sql);
                stmt.setString(1, request.getParameter("username"));
                stmt.setString(2, request.getParameter("password"));
                stmt.setString(3, request.getParameter("firstname"));
                stmt.setString(4, request.getParameter("lastname"));
                String email = request.getParameter("email");
                stmt.setString(5, (email == null || email.trim().length() == 0) ? null : email);
                stmt.setString(6, request.getParameter("ssn"));
                stmt.executeUpdate();
                adminNotice = "Staff member added.";

            } else if ("editStaff".equals(formAction)) {
                returnSection = "staff";
                String newPassword = request.getParameter("password");
                String email = request.getParameter("email");
                String emailValue = (email == null || email.trim().length() == 0) ? null : email;
                if (newPassword != null && newPassword.trim().length() > 0) {
                    String sql = "UPDATE User SET firstname = ?, lastname = ?, email = ?, password = ? WHERE username = ? AND type = 'e'";
                    stmt = conn.prepareStatement(sql);
                    stmt.setString(1, request.getParameter("firstname"));
                    stmt.setString(2, request.getParameter("lastname"));
                    stmt.setString(3, emailValue);
                    stmt.setString(4, newPassword);
                    stmt.setString(5, request.getParameter("username"));
                } else {
                    String sql = "UPDATE User SET firstname = ?, lastname = ?, email = ? WHERE username = ? AND type = 'e'";
                    stmt = conn.prepareStatement(sql);
                    stmt.setString(1, request.getParameter("firstname"));
                    stmt.setString(2, request.getParameter("lastname"));
                    stmt.setString(3, emailValue);
                    stmt.setString(4, request.getParameter("username"));
                }
                stmt.executeUpdate();
                adminNotice = "Staff member updated.";

            } else if ("deleteStaff".equals(formAction)) {
                returnSection = "staff";
                String sql = "DELETE FROM User WHERE username = ? AND type = 'e'";
                stmt = conn.prepareStatement(sql);
                stmt.setString(1, request.getParameter("username"));
                stmt.executeUpdate();
                adminNotice = "Staff member removed.";

            } else if ("addStation".equals(formAction)) {
              returnSection = "stations";
              String sql = "INSERT INTO Station (name, city, state) VALUES (?, ?, ?)";
              stmt = conn.prepareStatement(sql);
              stmt.setString(1, request.getParameter("stationName"));
              stmt.setString(2, request.getParameter("stationCity"));
              stmt.setString(3, request.getParameter("stationState"));
              stmt.executeUpdate();
              adminNotice = "Station added.";

            } else if ("deleteStation".equals(formAction)) {
              returnSection = "stations";
              String sql = "DELETE FROM Station WHERE station_id = ?";
              stmt = conn.prepareStatement(sql);
              stmt.setString(1, request.getParameter("stationId"));
              stmt.executeUpdate();
              adminNotice = "Station removed.";

            } else if ("addLine".equals(formAction)) {
                returnSection = "transit-lines";

                String sql = "INSERT INTO TransitLine (line_name, origin_station_id, dest_station_id, base_fare) VALUES (?, ?, ?, ?)";
                stmt = conn.prepareStatement(sql);
                stmt.setString(1, request.getParameter("lineName"));
                stmt.setString(2, request.getParameter("originStationId"));
                stmt.setString(3, request.getParameter("destStationId"));
                stmt.setString(4, request.getParameter("baseFare"));
                stmt.executeUpdate();
                adminNotice = "Transit line added.";

            } else if ("editLine".equals(formAction)) {
                returnSection = "transit-lines";
                String sql = "UPDATE TransitLine SET line_name = ?, base_fare = ? WHERE transit_line_id = ?";
                stmt = conn.prepareStatement(sql);
                stmt.setString(1, request.getParameter("lineName"));
                stmt.setString(2, request.getParameter("baseFare"));
                stmt.setString(3, request.getParameter("transitLineId"));
                stmt.executeUpdate();
                adminNotice = "Transit line updated.";

            } else if ("deleteLine".equals(formAction)) {
                returnSection = "transit-lines";
                String sql = "DELETE FROM TransitLine WHERE transit_line_id = ?";
                stmt = conn.prepareStatement(sql);
                stmt.setString(1, request.getParameter("transitLineId"));
                stmt.executeUpdate();
                adminNotice = "Transit line removed.";

            } else if ("addSchedule".equals(formAction)) {
                returnSection = "schedules";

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
                adminNotice = "Schedule added.";

            } else if ("editSchedule".equals(formAction)) {
                returnSection = "schedules";
                String sql = "UPDATE Schedule SET departure_datetime = ?, arrival_datetime = ? WHERE schedule_id = ?";
                stmt = conn.prepareStatement(sql);
                stmt.setString(1, request.getParameter("departure").replace("T", " ") + ":00");
                stmt.setString(2, request.getParameter("arrival").replace("T", " ") + ":00");
                stmt.setString(3, request.getParameter("scheduleId"));
                stmt.executeUpdate();
                adminNotice = "Schedule updated.";

            } else if ("deleteSchedule".equals(formAction)) {
                returnSection = "schedules";
                String sql = "DELETE FROM Schedule WHERE schedule_id = ?";
                stmt = conn.prepareStatement(sql);
                stmt.setString(1, request.getParameter("scheduleId"));
                stmt.executeUpdate();
                adminNotice = "Schedule removed.";

            } else if ("replyQuery".equals(formAction)) {
                returnSection = "customers";
                String sql = "UPDATE Question SET answer_text = ?, rep_username = ? WHERE question_id = ?";
                stmt = conn.prepareStatement(sql);
                stmt.setString(1, request.getParameter("answerText"));
                stmt.setString(2, (String) session.getAttribute("username"));
                stmt.setString(3, request.getParameter("questionId"));
                stmt.executeUpdate();
                adminNotice = "Reply sent.";

            } else if ("addFaq".equals(formAction)) {
                returnSection = "faq";
                String sql = "INSERT INTO FAQ (question_text, answer_text) VALUES (?, ?)";
                stmt = conn.prepareStatement(sql);
                stmt.setString(1, request.getParameter("questionText"));
                stmt.setString(2, request.getParameter("answerText"));
                stmt.executeUpdate();
                adminNotice = "FAQ added.";

            } else if ("editFaq".equals(formAction)) {
                returnSection = "faq";
                String sql = "UPDATE FAQ SET answer_text = ? WHERE faq_id = ?";
                stmt = conn.prepareStatement(sql);
                stmt.setString(1, request.getParameter("answerText"));
                stmt.setString(2, request.getParameter("faqId"));
                stmt.executeUpdate();
                adminNotice = "FAQ updated.";

            } else if ("deleteFaq".equals(formAction)) {
                returnSection = "faq";
                String sql = "DELETE FROM FAQ WHERE faq_id = ?";
                stmt = conn.prepareStatement(sql);
                stmt.setString(1, request.getParameter("faqId"));
                stmt.executeUpdate();
                adminNotice = "FAQ removed.";

            } else if ("addStop".equals(formAction)) {
                returnSection = "schedules";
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
                adminNotice = "Stop added.";

            } else if ("deleteStop".equals(formAction)) {
                returnSection = "schedules";
                returnExtraParams = "&stopScheduleId=" + request.getParameter("stopScheduleId");
                String sql = "DELETE FROM Stop WHERE schedule_id = ? AND station_id = ?";
                stmt = conn.prepareStatement(sql);
                stmt.setString(1, request.getParameter("stopScheduleId"));
                stmt.setString(2, request.getParameter("stopStationId"));
                stmt.executeUpdate();
                adminNotice = "Stop removed.";
            } else {
                adminError = "Unrecognized action requested.";
            }

        } catch (Exception e) {
            adminError = "Action failed: " + e.getMessage();
        } finally {
            if (stmt != null) try { stmt.close(); } catch (Exception e) {}
            if (conn != null) try { conn.close(); } catch (Exception e) {}
        }

        if (adminError == null) {
            response.sendRedirect(request.getContextPath() + "/admin.jsp?section=" + returnSection
                + returnExtraParams
                + "&notice=" + java.net.URLEncoder.encode(adminNotice, "UTF-8"));
            return;
        }
    }

    if (adminNotice == null && request.getParameter("notice") != null) {
        adminNotice = request.getParameter("notice");
    }
    String requestedSection = request.getParameter("section");
    if (requestedSection == null) { requestedSection = "dashboard"; }

    String filterMonth = request.getParameter("filterMonth");
    String filterYear = request.getParameter("filterYear");
    String filterLine = request.getParameter("filterLine");
    boolean hasReportFilter = (filterMonth != null && filterMonth.length() > 0)
            || (filterYear != null && filterYear.length() > 0)
            || (filterLine != null && filterLine.length() > 0);
    java.math.BigDecimal reportTotal = null;
    int reportCount = 0;

    if (hasReportFilter) {
        Connection conn = null;
        PreparedStatement stmt = null;
        ResultSet rs = null;
        try {
            String url = "jdbc:mysql://db:3306/train_reservation";
            Class.forName("com.mysql.jdbc.Driver").newInstance();
            conn = DriverManager.getConnection(url, "root", "rootpassword");

            StringBuilder sql = new StringBuilder(
                "SELECT COALESCE(SUM(r.total_fare),0) AS total, COUNT(*) AS cnt " +
                "FROM Reservation r JOIN Schedule s ON r.schedule_id = s.schedule_id " +
                "WHERE r.status = 'active'"
            );
            List<String> params = new ArrayList<String>();
            if (filterMonth != null && filterMonth.length() > 0) {
                sql.append(" AND MONTH(r.reservation_date) = ?");
                params.add(filterMonth);
            }
            if (filterYear != null && filterYear.length() > 0) {
                sql.append(" AND YEAR(r.reservation_date) = ?");
                params.add(filterYear);
            }
            if (filterLine != null && filterLine.length() > 0) {
                sql.append(" AND s.transit_line_id = ?");
                params.add(filterLine);
            }

            stmt = conn.prepareStatement(sql.toString());
            for (int i = 0; i < params.size(); i++) {
                stmt.setString(i + 1, params.get(i));
            }
            rs = stmt.executeQuery();
            if (rs.next()) {
                reportTotal = rs.getBigDecimal("total");
                reportCount = rs.getInt("cnt");
            }
        } catch (Exception e) {
            adminError = "Report failed: " + e.getMessage();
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
<title>Reserva Rail | Admin Panel</title>
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700;800&family=Material+Symbols+Outlined:wght,FILL@100..700,0..1&display=swap" rel="stylesheet">
<style>
:root {
  --color-primary: #000000;
  --color-on-primary: #ffffff;
  --color-primary-container: #131b2e;
  --color-primary-fixed: #dae2fd;

  --color-secondary: #505f76;
  --color-on-secondary-container: #54647a;
  --color-secondary-container: #d0e1fb;

  --color-error: #ba1a1a;

  --color-background: #f9f9ff;
  --color-on-background: #111c2d;
  --color-surface: #f9f9ff;
  --color-on-surface: #111c2d;
  --color-on-surface-variant: #45464d;

  --color-surface-container-lowest: #ffffff;
  --color-surface-container-low: #f0f3ff;
  --color-surface-container: #e7eeff;
  --color-surface-container-high: #dee8ff;
  --color-surface-container-highest: #d8e3fb;

  --color-outline: #76777d;
  --color-outline-variant: #c6c6cd;

  --color-success-bg: #dcfce7;
  --color-success-bg-subtle: #f0fdf4;
  --color-success-border: #bbf7d0;
  --color-success-text: #15803d;
  --color-success-dot: #22c55e;

  --color-info-bg: #eff6ff;
  --color-info-border: #bfdbfe;
  --color-info-text: #1d4ed8;

  --color-warning-bg: #fff7ed;
  --color-warning-border: #fed7aa;
  --color-warning-text: #c2410c;

  --color-caution-dot: #facc15;
  --color-caution-text: #ca8a04;

  --radius-sm: 2px;
  --radius-lg: 4px;
  --radius-xl: 8px;
  --radius-full: 12px;
  --radius-circle: 999px;

  --space-xs: 4px;
  --space-sm: 8px;
  --space-md: 16px;
  --space-lg: 24px;
  --space-xl: 40px;

  --font-base: 'Inter', -apple-system, BlinkMacSystemFont, sans-serif;
  --sidebar-width: 256px;
}

* { box-sizing: border-box; }
html, body { height: 100%; }
body {
  margin: 0;
  font-family: var(--font-base);
  background-color: var(--color-background);
  color: var(--color-on-background);
  -webkit-font-smoothing: antialiased;
}
a { text-decoration: none; color: inherit; }
button { font-family: inherit; border: none; background: none; cursor: pointer; color: inherit; }
select, input { font-family: inherit; font-size: inherit; color: inherit; }
h1, h2, h3, h4, p { margin: 0; }
.material-symbols-outlined {
  font-variation-settings: 'FILL' 0, 'wght' 400, 'GRAD' 0, 'opsz' 24;
  font-size: 24px;
  line-height: 1;
}
.custom-scrollbar::-webkit-scrollbar { width: 4px; }
.custom-scrollbar::-webkit-scrollbar-track { background: transparent; }
.custom-scrollbar::-webkit-scrollbar-thumb { background: var(--color-surface-container-highest); border-radius: 10px; }

.app-sidebar {
  display: none;
  position: fixed;
  top: 0; left: 0;
  height: 100vh;
  width: var(--sidebar-width);
  background-color: var(--color-surface-container-lowest);
  border-right: 1px solid var(--color-outline-variant);
  box-shadow: 0 1px 3px rgba(17, 28, 45, 0.06);
  flex-direction: column;
  padding: var(--space-md);
  gap: var(--space-sm);
  z-index: 40;
}
@media (min-width: 768px) { .app-sidebar { display: flex; } }

.app-main { margin-left: 0; min-height: 100vh; padding: var(--space-lg); }
@media (min-width: 768px) { .app-main { margin-left: var(--sidebar-width); } }
@media (min-width: 1024px) { .app-main { padding: var(--space-xl); } }
.content-container { max-width: 1200px; margin: 0 auto; }

.page-section { display: none; }
.page-section.active { display: block; }

.brand { display: flex; align-items: center; gap: var(--space-md); padding: var(--space-sm) var(--space-md); margin-bottom: var(--space-md); }
.brand-mark { width: 40px; height: 40px; background-color: var(--color-primary); border-radius: var(--radius-xl); display: flex; align-items: center; justify-content: center; flex-shrink: 0; }
.brand-mark .material-symbols-outlined { color: var(--color-on-primary); }
.brand-name { font-size: 24px; line-height: 32px; font-weight: 700; color: var(--color-primary); }
.brand-subtitle { font-size: 12px; letter-spacing: 0.05em; color: var(--color-secondary); text-transform: uppercase; }

.sidebar-nav { flex: 1; display: flex; flex-direction: column; gap: 4px; overflow-y: auto; }
.nav-link {
  display: flex; align-items: center; gap: var(--space-md);
  padding: var(--space-md); border-radius: var(--radius-xl);
  color: var(--color-secondary); font-size: 14px; font-weight: 500; letter-spacing: 0.01em;
  transition: background-color .15s ease, color .15s ease, transform .1s ease;
}
.nav-link:hover { background-color: var(--color-surface-container-low); }
.nav-link:active { transform: scale(0.96); }
.nav-link.active { background-color: var(--color-secondary-container); color: var(--color-on-secondary-container); font-weight: 600; }
.nav-link.active .material-symbols-outlined { font-variation-settings: 'FILL' 1; }

.sidebar-footer { margin-top: auto; border-top: 1px solid var(--color-outline-variant); padding-top: var(--space-md); display: flex; flex-direction: column; gap: 4px; }
.signout-link .material-symbols-outlined { color: var(--color-error); }

.page-header { display: flex; flex-direction: column; gap: var(--space-md); margin-bottom: var(--space-xl); }
@media (min-width: 768px) { .page-header { flex-direction: row; align-items: center; justify-content: space-between; } }
.page-title { font-size: 32px; line-height: 40px; font-weight: 600; letter-spacing: -0.01em; }
.page-subtitle { font-size: 16px; line-height: 24px; color: var(--color-secondary); margin-top: var(--space-sm); }
.page-header-actions { display: flex; gap: var(--space-md); flex-wrap: wrap; }

.btn {
  display: inline-flex; align-items: center; gap: var(--space-sm);
  padding: var(--space-sm) var(--space-md); border-radius: var(--radius-xl);
  font-size: 14px; font-weight: 600; white-space: nowrap;
  transition: transform .1s ease, opacity .15s ease, background-color .15s ease;
}
.btn:active { transform: scale(0.96); }
.btn-primary { background-color: var(--color-primary); color: var(--color-on-primary); }
.btn-primary:hover { opacity: .9; }
.btn-lg { padding: var(--space-md) var(--space-lg); }
.btn-outline { border: 1px solid var(--color-outline-variant); background-color: var(--color-surface-container-lowest); color: var(--color-secondary); }
.btn-outline:hover { background-color: var(--color-surface-container-low); }
.btn-icon { padding: var(--space-sm); border-radius: var(--radius-lg); color: var(--color-secondary); }
.btn-icon:hover { background-color: var(--color-surface-container-low); }

.card { background-color: var(--color-surface-container-lowest); border: 1px solid var(--color-outline-variant); border-radius: var(--radius-xl); overflow: hidden; }
.card + .card { margin-top: var(--space-lg); }
.card-header { padding: var(--space-lg); border-bottom: 1px solid var(--color-outline-variant); display: flex; flex-direction: column; gap: var(--space-md); }
@media (min-width: 768px) { .card-header { flex-direction: row; align-items: center; justify-content: space-between; } }
.card-header-block { padding: var(--space-lg); border-bottom: 1px solid var(--color-outline-variant); display: flex; flex-direction: column; gap: var(--space-md); }
.card-heading { font-size: 24px; line-height: 32px; font-weight: 600; }
.card-subtext { font-size: 16px; color: var(--color-secondary); }
.card-body { padding: 0 var(--space-md) var(--space-md); }

.report-filters { display: flex; flex-wrap: wrap; gap: var(--space-sm); align-items: center; }
.report-figure { display: flex; align-items: baseline; gap: var(--space-sm); flex-wrap: wrap; padding: var(--space-md) 0; }
.report-amount { font-size: 32px; line-height: 40px; font-weight: 700; color: var(--color-primary); }
.report-hint { font-size: 12px; color: var(--color-secondary); font-style: italic; margin-left: var(--space-md); }

.filter-bar { display: flex; flex-wrap: wrap; align-items: center; gap: var(--space-md); }
.filter-group { display: flex; align-items: center; gap: var(--space-sm); }
.filter-group.grow { flex: 1; min-width: 220px; }
.filter-group > span { color: var(--color-secondary); font-size: 14px; font-weight: 500; white-space: nowrap; }
.filter-group .text-input, .filter-group .select { width: 100%; }

.select, .text-input {
  background-color: var(--color-surface-container-low); border: none; border-radius: var(--radius-lg);
  padding: var(--space-sm) var(--space-md); font-size: 14px; font-weight: 500; color: var(--color-on-surface);
}
.select:focus, .text-input:focus { outline: 2px solid var(--color-primary); }

.search-box { position: relative; flex: 1; min-width: 220px; max-width: 420px; }
.search-box input { width: 100%; padding: var(--space-sm) var(--space-md); border: 1px solid var(--color-outline-variant); border-radius: var(--radius-circle); font-size: 15px; background: #fff; }
.search-box input:focus { outline: none; border-color: var(--color-primary); box-shadow: 0 0 0 3px rgba(17,28,45,0.08); }

.table-toolbar { padding: var(--space-md); border-bottom: 1px solid var(--color-outline-variant); display: flex; justify-content: space-between; align-items: center; gap: var(--space-md); flex-wrap: wrap; background-color: rgba(240,243,255,0.4); }
.toolbar-actions { display: flex; gap: var(--space-sm); }

.table-wrap { overflow-x: auto; }
.data-table { width: 100%; border-collapse: collapse; text-align: left; }
.data-table thead tr { background-color: var(--color-surface-container-low); border-bottom: 1px solid var(--color-outline-variant); }
.data-table th { padding: var(--space-md) var(--space-lg); font-size: 12px; letter-spacing: 0.05em; font-weight: 600; color: var(--color-secondary); text-transform: uppercase; }
.data-table td { padding: var(--space-md) var(--space-lg); font-size: 16px; border-bottom: 1px solid var(--color-outline-variant); vertical-align: middle; }
.data-table tbody tr { transition: background-color .15s ease; }
.data-table tbody tr:hover { background-color: var(--color-surface-container-low); }
.data-table tbody tr:last-child td { border-bottom: none; }
.text-right { text-align: right; }
.text-center { text-align: center; }
.cell-actions { display: flex; gap: var(--space-md); justify-content: flex-end; }
.icon-btn { color: var(--color-secondary); transition: color .15s ease; }
.icon-btn:hover { color: var(--color-primary); }
.icon-btn.danger:hover { color: var(--color-error); }

.person-cell { display: flex; align-items: center; gap: var(--space-md); }
.avatar { width: 40px; height: 40px; border-radius: 50%; background-color: var(--color-surface-container-high); display: flex; align-items: center; justify-content: center; font-weight: 700; color: var(--color-primary); flex-shrink: 0; }
.person-name { font-weight: 600; }
.person-sub { color: var(--color-secondary); font-size: 12px; margin-top: 2px; }

.badge { display: inline-flex; align-items: center; gap: 4px; padding: 2px 8px; border-radius: var(--radius-circle); font-size: 12px; font-weight: 700; white-space: nowrap; }
.badge-neutral { background-color: var(--color-surface-container); color: var(--color-on-surface-variant); }
.badge-success { background-color: var(--color-success-bg); color: var(--color-success-text); }
.badge-outline-success { background-color: var(--color-success-bg-subtle); color: var(--color-success-text); border: 1px solid var(--color-success-border); }
.badge-outline-info { background-color: var(--color-info-bg); color: var(--color-info-text); border: 1px solid var(--color-info-border); }
.badge-outline-warning { background-color: var(--color-warning-bg); color: var(--color-warning-text); border: 1px solid var(--color-warning-border); }
.badge-muted { background-color: var(--color-surface-container-high); color: var(--color-secondary); border: 1px solid var(--color-outline-variant); }
.badge-tag { background-color: var(--color-secondary-container); color: var(--color-on-secondary-container); font-size: 10px; padding: 2px 6px; border-radius: 4px; }

.status-row { display: flex; align-items: center; gap: 6px; font-size: 14px; font-weight: 500; }
.status-dot { width: 8px; height: 8px; border-radius: 50%; display: inline-block; }
.dot-success { background-color: var(--color-success-dot); } .text-success { color: var(--color-success-text); }
.dot-error { background-color: var(--color-error); } .text-error { color: var(--color-error); }
.dot-caution { background-color: var(--color-caution-dot); } .text-caution { color: var(--color-caution-text); }

.pagination { display: flex; align-items: center; justify-content: space-between; padding: var(--space-md) var(--space-lg); border-top: 1px solid var(--color-outline-variant); color: var(--color-secondary); font-size: 14px; flex-wrap: wrap; gap: var(--space-sm); }
.page-buttons { display: flex; align-items: center; gap: 8px; }
.page-btn { min-width: 32px; height: 32px; padding: 0 8px; border-radius: var(--radius-lg); border: 1px solid var(--color-outline-variant); display: inline-flex; align-items: center; justify-content: center; background-color: var(--color-surface-container-lowest); font-size: 14px; transition: background-color .15s ease; }
.page-btn:hover:not(:disabled) { background-color: var(--color-surface-container-low); }
.page-btn.active { background-color: var(--color-primary); color: var(--color-on-primary); border-color: var(--color-primary); font-weight: 700; }
.page-btn:disabled { opacity: .45; cursor: not-allowed; }
.page-ellipsis { color: var(--color-secondary); padding: 0 4px; }

.dashboard-grid { display: grid; grid-template-columns: repeat(12,1fr); gap: var(--space-lg); }
.col-main { grid-column: span 12; display: flex; flex-direction: column; gap: var(--space-lg); }
.col-side { grid-column: span 12; display: flex; flex-direction: column; gap: var(--space-lg); }
@media (min-width: 1024px) { .col-main { grid-column: span 8; } .col-side { grid-column: span 4; } }
.section-label { padding: 0 var(--space-sm); font-size: 14px; font-weight: 700; letter-spacing: 0.1em; text-transform: uppercase; color: var(--color-secondary); }

.reservation-grid { display: grid; grid-template-columns: 1fr; gap: var(--space-lg); }
@media (min-width: 768px) { .reservation-grid { grid-template-columns: 1fr 1fr; } }
.reservation-card { padding: var(--space-md); background-color: var(--color-surface); border: 1px solid var(--color-outline-variant); border-radius: var(--radius-xl); transition: box-shadow .15s ease; }
.reservation-card:hover { box-shadow: 0 6px 16px rgba(17,28,45,0.08); }
.reservation-card-top { display: flex; justify-content: space-between; align-items: flex-start; margin-bottom: var(--space-md); }
.reservation-name { font-size: 18px; font-weight: 700; }
.reservation-id { font-size: 12px; color: var(--color-secondary); margin-top: 2px; }
.reservation-line { display: flex; align-items: center; gap: 8px; color: var(--color-secondary); margin-bottom: var(--space-lg); font-size: 14px; }
.reservation-line .material-symbols-outlined { font-size: 18px; }
.reservation-card-bottom { display: flex; justify-content: space-between; align-items: center; padding-top: var(--space-md); border-top: 1px solid var(--color-outline-variant); }
.reservation-price { font-weight: 700; color: var(--color-primary); }
.link-btn { display: inline-flex; align-items: center; gap: 4px; color: var(--color-primary); font-weight: 700; font-size: 14px; }

.spotlight-card { background-color: var(--color-primary); color: var(--color-on-primary); padding: var(--space-lg); border-radius: var(--radius-xl); position: relative; overflow: hidden; box-shadow: 0 6px 16px rgba(17,28,45,0.15); }
.spotlight-eyebrow { font-size: 12px; letter-spacing: 0.05em; text-transform: uppercase; color: var(--color-primary-fixed); margin-bottom: 4px; }
.spotlight-title { font-size: 24px; font-weight: 600; margin-bottom: var(--space-md); }
.spotlight-name { font-size: 18px; font-weight: 700; }
.spotlight-meta { font-size: 14px; color: rgba(218,226,253,0.8); margin-top: 4px; }
.spotlight-icon { position: absolute; bottom: -16px; right: -16px; font-size: 140px; color: rgba(255,255,255,0.1); font-variation-settings: 'FILL' 1; }

.volume-card { padding: var(--space-lg); }
.volume-title { font-size: 14px; font-weight: 700; margin-bottom: var(--space-md); }
.volume-list { display: flex; flex-direction: column; gap: var(--space-md); }
.volume-row { display: flex; align-items: center; justify-content: space-between; }
.volume-label { display: flex; align-items: center; gap: 8px; font-size: 14px; }
.volume-rank { width: 24px; color: var(--color-secondary); font-weight: 700; }
.volume-value { font-weight: 700; color: var(--color-primary); }
.volume-track { width: 100%; height: 4px; background-color: var(--color-surface-container-low); border-radius: 999px; margin-top: 8px; overflow: hidden; }
.volume-fill { height: 100%; background-color: var(--color-primary); border-radius: 999px; transition: width 1s cubic-bezier(.2,.8,.2,1); }

.faq-question { font-weight: 600; }
.faq-answer { font-size: 12px; color: var(--color-outline); margin-top: 4px; max-width: 480px; }

.fab { position: fixed; bottom: var(--space-lg); right: var(--space-lg); width: 56px; height: 56px; background-color: var(--color-primary); color: var(--color-on-primary); border-radius: 50%; display: flex; align-items: center; justify-content: center; box-shadow: 0 6px 16px rgba(17,28,45,0.2); transition: transform .15s ease; }
.fab:hover { transform: scale(1.06); }
.fab:active { transform: scale(0.95); }
@media (min-width: 768px) { .fab { display: none; } }


.mb-lg { margin-bottom: var(--space-lg); }
.staff-alert { padding: var(--space-sm) var(--space-md); border-radius: var(--radius-lg); font-size: 14px; margin-bottom: var(--space-lg); }
.staff-alert-error { background-color: #ffdad6; color: var(--color-error); }
.staff-alert-success { background-color: var(--color-success-bg); color: var(--color-success-text); }
.staff-form-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(180px, 1fr)); gap: var(--space-md); }
.staff-form textarea.text-input { font-family: var(--font-base); }
</style>
</head>
<body>

<aside class="app-sidebar">
  <div class="brand">
    <div class="brand-mark"><span class="material-symbols-outlined">directions_railway</span></div>
    <div>
      <h1 class="brand-name">Reserva</h1>
      <p class="brand-subtitle">Admin Panel</p>
    </div>
  </div>
  <nav class="sidebar-nav custom-scrollbar">
    <a href="#" class="nav-link<%= "dashboard".equals(requestedSection) ? " active" : "" %>" data-target="page-dashboard">
      <span class="material-symbols-outlined">dashboard</span><span>Dashboard</span>
    </a>
    <a href="#" class="nav-link<%= "stations".equals(requestedSection) ? " active" : "" %>" data-target="page-stations">
      <span class="material-symbols-outlined">train</span><span>Stations</span>
    </a>
    <a href="#" class="nav-link<%= "transit-lines".equals(requestedSection) ? " active" : "" %>" data-target="page-transit-lines">
      <span class="material-symbols-outlined">directions_railway</span><span>Transit Lines</span>
    </a>
    <a href="#" class="nav-link<%= "schedules".equals(requestedSection) ? " active" : "" %>" data-target="page-schedules">
      <span class="material-symbols-outlined">calendar_today</span><span>Schedules</span>
    </a>
    <a href="#" class="nav-link<%= "staff".equals(requestedSection) ? " active" : "" %>" data-target="page-staff">
      <span class="material-symbols-outlined">badge</span><span>Staff Management</span>
    </a>
    <a href="#" class="nav-link<%= "customers".equals(requestedSection) ? " active" : "" %>" data-target="page-customers">
      <span class="material-symbols-outlined">group</span><span>Customers</span>
    </a>
    <a href="#" class="nav-link<%= "faq".equals(requestedSection) ? " active" : "" %>" data-target="page-faq">
      <span class="material-symbols-outlined">question_answer</span><span>FAQ Management</span>
    </a>
    <a href="#" class="nav-link<%= "reports".equals(requestedSection) ? " active" : "" %>" data-target="page-reports">
      <span class="material-symbols-outlined">bar_chart</span><span>Reports</span>
    </a>
  </nav>
  <div class="sidebar-footer">
    <a href="<%= request.getContextPath() %>/logout.jsp" class="nav-link signout-link">
      <span class="material-symbols-outlined">logout</span><span>Sign Out</span>
    </a>
  </div>
</aside>

<main class="app-main">
  <%
      List<String[]> dashLines = new ArrayList<String[]>();
      List<String[]> dashReservations = new ArrayList<String[]>();
      String[] dashTopCustomer = null;
      List<String[]> dashLineVolume = new ArrayList<String[]>();
      int dashMaxVolume = 1;

      Connection dashConn = null;
      Statement dashStmt = null;
      ResultSet dashRs = null;
      try {
          String url = "jdbc:mysql://db:3306/train_reservation";
          Class.forName("com.mysql.jdbc.Driver").newInstance();
          dashConn = DriverManager.getConnection(url, "root", "rootpassword");
          dashStmt = dashConn.createStatement();

          dashRs = dashStmt.executeQuery("SELECT transit_line_id, line_name FROM TransitLine ORDER BY line_name");
          while (dashRs.next()) {
              dashLines.add(new String[] { dashRs.getString("transit_line_id"), dashRs.getString("line_name") });
          }
          dashRs.close();

          dashRs = dashStmt.executeQuery(
              "SELECT r.reservation_num, r.status, r.total_fare, u.firstname, u.lastname, tl.line_name " +
              "FROM Reservation r " +
              "JOIN User u ON r.username = u.username " +
              "JOIN Schedule s ON r.schedule_id = s.schedule_id " +
              "JOIN TransitLine tl ON s.transit_line_id = tl.transit_line_id " +
              "ORDER BY r.reservation_date DESC LIMIT 6"
          );
          while (dashRs.next()) {
              dashReservations.add(new String[] {
                  dashRs.getString("reservation_num"), dashRs.getString("status"),
                  dashRs.getString("total_fare"), dashRs.getString("firstname"),
                  dashRs.getString("lastname"), dashRs.getString("line_name")
              });
          }
          dashRs.close();

          dashRs = dashStmt.executeQuery(
              "SELECT u.firstname, u.lastname, COALESCE(SUM(r.total_fare),0) AS revenue FROM Reservation r " +
              "JOIN User u ON r.username = u.username WHERE r.status = 'active' " +
              "GROUP BY u.username ORDER BY revenue DESC LIMIT 1"
          );
          if (dashRs.next()) {
              dashTopCustomer = new String[] { dashRs.getString("firstname"), dashRs.getString("lastname"),
                  String.format("%,.2f", dashRs.getBigDecimal("revenue")) };
          }
          dashRs.close();

          {
              StringBuilder topLinesSql = new StringBuilder(
                  "SELECT tl.line_name, COUNT(*) AS cnt FROM Reservation r " +
                  "JOIN Schedule s ON r.schedule_id = s.schedule_id " +
                  "JOIN TransitLine tl ON s.transit_line_id = tl.transit_line_id WHERE 1=1"
              );
              List<String> topLinesParams = new ArrayList<String>();
              if (filterMonth != null && filterMonth.length() > 0) {
                  topLinesSql.append(" AND MONTH(r.reservation_date) = ?");
                  topLinesParams.add(filterMonth);
              }
              if (filterYear != null && filterYear.length() > 0) {
                  topLinesSql.append(" AND YEAR(r.reservation_date) = ?");
                  topLinesParams.add(filterYear);
              }
              topLinesSql.append(" GROUP BY tl.line_name ORDER BY cnt DESC LIMIT 5");
              PreparedStatement topLinesStmt = dashConn.prepareStatement(topLinesSql.toString());
              for (int i = 0; i < topLinesParams.size(); i++) {
                  topLinesStmt.setString(i + 1, topLinesParams.get(i));
              }
              dashRs = topLinesStmt.executeQuery();
          }
          while (dashRs.next()) {
              String cnt = dashRs.getString("cnt");
              dashLineVolume.add(new String[] { dashRs.getString("line_name"), cnt });
              if (Integer.parseInt(cnt) > dashMaxVolume) { dashMaxVolume = Integer.parseInt(cnt); }
          }
          dashRs.close();

      } catch (Exception e) {
          if (adminError == null) { adminError = "Could not load dashboard: " + e.getMessage(); }
      } finally {
          if (dashRs != null)   try { dashRs.close(); }   catch (Exception e) {}
          if (dashStmt != null) try { dashStmt.close(); } catch (Exception e) {}
          if (dashConn != null) try { dashConn.close(); } catch (Exception e) {}
      }
  %>
  <section id="page-dashboard" class="page-section<%= "dashboard".equals(requestedSection) ? " active" : "" %>">
    <div class="content-container">
      <header class="page-header">
        <div>
          <h2 class="page-title">System Performance Overview</h2>
          <p class="page-subtitle">Real-time insights across your rail transit operations.</p>
        </div>
      </header>

      <% if (adminError != null) { %>
        <div class="staff-alert staff-alert-error"><%= escapeHtml(adminError) %></div>
      <% } else if (adminNotice != null) { %>
        <div class="staff-alert staff-alert-success"><%= escapeHtml(adminNotice) %></div>
      <% } %>

      <div class="dashboard-grid">
        <div class="col-main">

          <section class="card">
            <div class="card-header">
              <div>
                <h4 class="card-heading">Sales Report</h4>
                <p class="card-subtext">Select at least one filter to generate a report.</p>
              </div>
              <form method="get" action="admin.jsp" class="report-filters">
                <input type="hidden" name="section" value="dashboard">
                <select class="select" name="filterMonth">
                  <option value="">Select Month</option>
                  <% String[] monthNames = { "January","February","March","April","May","June","July","August","September","October","November","December" };
                     for (int m = 1; m <= 12; m++) { %>
                    <option value="<%= m %>" <%= String.valueOf(m).equals(filterMonth) ? "selected" : "" %>><%= monthNames[m-1] %></option>
                  <% } %>
                </select>
                <select class="select" name="filterYear">
                  <option value="">Select Year</option>
                  <% int nowYear = java.time.Year.now().getValue();
                     for (int y = nowYear; y >= nowYear - 3; y--) { %>
                    <option value="<%= y %>" <%= String.valueOf(y).equals(filterYear) ? "selected" : "" %>><%= y %></option>
                  <% } %>
                </select>
                <select class="select" name="filterLine">
                  <option value="">Select Line</option>
                  <% for (String[] line : dashLines) { %>
                    <option value="<%= line[0] %>" <%= line[0].equals(filterLine) ? "selected" : "" %>><%= escapeHtml(line[1]) %></option>
                  <% } %>
                </select>
                <button class="btn btn-primary" type="submit">Generate Report</button>
              </form>
            </div>
            <div class="card-body">
              <div class="report-figure">
                <% if (hasReportFilter && reportTotal != null) { %>
                  <span class="report-amount">$<%= String.format("%,.2f", reportTotal) %></span>
                  <span class="report-hint"><%= reportCount %> active reservation<%= reportCount == 1 ? "" : "s" %> matched</span>
                <% } else { %>
                  <span class="report-amount">$ --</span>
                  <span class="report-hint">Please apply filters to view data</span>
                <% } %>
              </div>
            </div>
          </section>

          <section class="card">
            <div class="card-header-block">
              <h4 class="card-heading">Reservations Listing</h4>
              <p class="card-subtext">Most recent reservations across all lines.</p>
            </div>
            <div class="card-body" style="padding-top:24px;">
              <% if (dashReservations.isEmpty()) { %>
                <p class="card-subtext">No reservations yet.</p>
              <% } else { %>
              <div class="reservation-grid">
                <% for (String[] resv : dashReservations) {
                     boolean isActive = "active".equals(resv[1]); %>
                <div class="reservation-card">
                  <div class="reservation-card-top">
                    <div>
                      <p class="reservation-name"><%= escapeHtml(resv[3]) %> <%= escapeHtml(resv[4]) %></p>
                      <p class="reservation-id">#RES-<%= resv[0] %></p>
                    </div>
                    <span class="badge <%= isActive ? "badge-success" : "badge-neutral" %>"><%= isActive ? "Confirmed" : "Cancelled" %></span>
                  </div>
                  <div class="reservation-line">
                    <span class="material-symbols-outlined">train</span>
                    <span><%= escapeHtml(resv[5]) %></span>
                  </div>
                  <div class="reservation-card-bottom">
                    <p class="reservation-price">$<%= resv[2] %></p>
                  </div>
                </div>
                <% } %>
              </div>
              <% } %>
            </div>
          </section>
        </div>

        <div class="col-side">
          <div class="section-label"><h4>Performance Insights</h4></div>

          <div class="spotlight-card">
            <p class="spotlight-eyebrow">Elite Performance</p>
            <h4 class="spotlight-title">Top Customer</h4>
            <div>
              <% if (dashTopCustomer != null) { %>
                <p class="spotlight-name"><%= escapeHtml(dashTopCustomer[0]) %> <%= escapeHtml(dashTopCustomer[1]) %></p>
                <p class="spotlight-meta">$<%= dashTopCustomer[2] %> in bookings</p>
              <% } else { %>
                <p class="spotlight-name">No data yet</p>
                <p class="spotlight-meta">$0.00 in bookings</p>
              <% } %>
            </div>
            <span class="material-symbols-outlined spotlight-icon">workspace_premium</span>
          </div>

          <div class="card volume-card">
            <h4 class="volume-title">Top 5 Transit Lines by Volume<% if ((filterMonth != null && filterMonth.length() > 0) || (filterYear != null && filterYear.length() > 0)) { %> (Filtered Period)<% } else { %> (All-Time)<% } %></h4>
            <% if (dashLineVolume.isEmpty()) { %>
              <p class="card-subtext">No reservation data yet.</p>
            <% } else { %>
            <div class="volume-list">
              <% int dashRank = 1;
                 for (String[] lv : dashLineVolume) {
                   int pct = (int) Math.round((Double.parseDouble(lv[1]) / dashMaxVolume) * 100); %>
              <div>
                <div class="volume-row">
                  <span class="volume-label"><span class="volume-rank"><%= dashRank < 10 ? "0" + dashRank : String.valueOf(dashRank) %></span><%= escapeHtml(lv[0]) %></span>
                  <span class="volume-value"><%= lv[1] %></span>
                </div>
                <div class="volume-track"><div class="volume-fill" data-target-width="<%= pct %>%"></div></div>
              </div>
              <% dashRank++; } %>
            </div>
            <% } %>
          </div>
        </div>
      </div>
    </div>
  </section>
  <%
      List<String[]> stationList = new ArrayList<String[]>();
      Connection stConn = null;
      Statement stStmt = null;
      ResultSet stRs = null;
      try {
          String url = "jdbc:mysql://db:3306/train_reservation";
          Class.forName("com.mysql.jdbc.Driver").newInstance();
          stConn = DriverManager.getConnection(url, "root", "rootpassword");
          stStmt = stConn.createStatement();
          stRs = stStmt.executeQuery("SELECT station_id, name, city, state FROM Station ORDER BY name, city");
          while (stRs.next()) {
              stationList.add(new String[] {
                  stRs.getString("station_id"), stRs.getString("name"), stRs.getString("city"), stRs.getString("state")
              });
          }
      } catch (Exception e) {
          if (adminError == null) { adminError = "Could not load stations: " + e.getMessage(); }
      } finally {
          if (stRs != null)   try { stRs.close(); }   catch (Exception e) {}
          if (stStmt != null) try { stStmt.close(); } catch (Exception e) {}
          if (stConn != null) try { stConn.close(); } catch (Exception e) {}
      }
  %>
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
          if (adminError == null) { adminError = "Could not load transit lines: " + e.getMessage(); }
      } finally {
          if (tlRs != null)   try { tlRs.close(); }   catch (Exception e) {}
          if (tlStmt != null) try { tlStmt.close(); } catch (Exception e) {}
          if (tlConn != null) try { tlConn.close(); } catch (Exception e) {}
      }
  %>
  <section id="page-transit-lines" class="page-section<%= "transit-lines".equals(requestedSection) ? " active" : "" %>">
    <div class="content-container">
      <header class="page-header">
        <div>
          <h2 class="page-title">Transit Lines</h2>
          <p class="page-subtitle">Monitor and configure railway corridors and operational infrastructure.</p>
        </div>
        <div class="page-header-actions">
          <button class="btn btn-primary btn-lg" type="button" onclick="togglePanel('addLinePanel')"><span class="material-symbols-outlined">add</span>Add New Line</button>
        </div>
      </header>

      <% if ("transit-lines".equals(requestedSection)) { %>
        <% if (adminError != null) { %><div class="staff-alert staff-alert-error"><%= escapeHtml(adminError) %></div><% }
           else if (adminNotice != null) { %><div class="staff-alert staff-alert-success"><%= escapeHtml(adminNotice) %></div><% } %>
      <% } %>

      <div class="card" id="addLinePanel" style="display:none;">
        <div class="card-header-block">
          <h4 class="card-heading">Add New Line</h4>
          <form method="post" action="admin.jsp" class="staff-form">
            <input type="hidden" name="formAction" value="addLine">
            <div class="staff-form-grid">
              <div class="filter-group"><span>Line Name</span><input class="text-input" type="text" name="lineName" required></div>
              <div class="filter-group"><span>Base Fare ($)</span><input class="text-input" type="number" step="0.01" min="0" name="baseFare" required></div>
              <div class="filter-group">
                <span>Origin Station</span>
                <select class="select" name="originStationId" required>
                  <option value="">Choose a station...</option>
                  <% for (String[] st : stationList) { %>
                    <option value="<%= st[0] %>"><%= escapeHtml(st[1]) %>, <%= escapeHtml(st[2]) %></option>
                  <% } %>
                </select>
              </div>
              <div class="filter-group">
                <span>Destination Station</span>
                <select class="select" name="destStationId" required>
                  <option value="">Choose a station...</option>
                  <% for (String[] st : stationList) { %>
                    <option value="<%= st[0] %>"><%= escapeHtml(st[1]) %>, <%= escapeHtml(st[2]) %></option>
                  <% } %>
                </select>
              </div>
            </div>
            <div style="margin-top:var(--space-md); display:flex; gap:var(--space-sm);">
              <button type="submit" class="btn btn-primary">Save Line</button>
              <button type="button" class="btn btn-outline" onclick="togglePanel('addLinePanel')">Cancel</button>
            </div>
          </form>
        </div>
      </div>

      <section class="card">
        <div class="table-toolbar">
          <div class="search-box">
            <input type="text" id="transit-search" placeholder="Search line name or route...">
          </div>
        </div>
        <div class="table-wrap">
          <table class="data-table" id="transit-table">
            <thead>
              <tr>
                <th>Line Name</th>
                <th>Route (Origin &rarr; Destination)</th>
                <th>Base Fare</th>
                <th class="text-right">Actions</th>
              </tr>
            </thead>
            <tbody>
              <% if (lineList.isEmpty()) { %>
              <tr><td colspan="4" style="text-align:center; padding:32px; color:var(--color-secondary);">No transit lines yet. Use "Add New Line" to create one.</td></tr>
              <% } %>
              <% int lineIdx = 0;
                 for (String[] line : lineList) { %>
              <tr>
                <td><div class="person-name"><%= escapeHtml(line[1]) %></div><div class="person-sub">ID: <%= line[0] %></div></td>
                <td><%= escapeHtml(line[3]) %>, <%= escapeHtml(line[4]) %> &rarr; <%= escapeHtml(line[5]) %>, <%= escapeHtml(line[6]) %></td>
                <td><strong>$<%= line[2] %></strong></td>
                <td class="cell-actions">
                  <button class="icon-btn" title="Edit" type="button" onclick="togglePanel('editLine-<%= lineIdx %>')"><span class="material-symbols-outlined">edit</span></button>
                  <form method="post" action="admin.jsp" style="display:inline;" onsubmit="return confirm('Remove this transit line?');">
                    <input type="hidden" name="formAction" value="deleteLine">
                    <input type="hidden" name="transitLineId" value="<%= line[0] %>">
                    <button class="icon-btn danger" title="Delete" type="submit"><span class="material-symbols-outlined">delete</span></button>
                  </form>
                </td>
              </tr>
              <tr id="editLine-<%= lineIdx %>" style="display:none;">
                <td colspan="4">
                  <form method="post" action="admin.jsp" class="staff-form">
                    <input type="hidden" name="formAction" value="editLine">
                    <input type="hidden" name="transitLineId" value="<%= line[0] %>">
                    <div class="staff-form-grid">
                      <div class="filter-group"><span>Line Name</span><input class="text-input" type="text" name="lineName" value="<%= escapeHtml(line[1]) %>" required></div>
                      <div class="filter-group"><span>Base Fare ($)</span><input class="text-input" type="number" step="0.01" min="0" name="baseFare" value="<%= line[2] %>" required></div>
                    </div>
                    <div style="margin-top:var(--space-md); display:flex; gap:var(--space-sm);">
                      <button type="submit" class="btn btn-primary">Save Changes</button>
                      <button type="button" class="btn btn-outline" onclick="togglePanel('editLine-<%= lineIdx %>')">Cancel</button>
                    </div>
                  </form>
                </td>
              </tr>
              <% lineIdx++; } %>
            </tbody>
          </table>
        </div>
        <div class="pagination">
          <span><%= lineList.size() %> transit line<%= lineList.size() == 1 ? "" : "s" %></span>
        </div>
      </section>
    </div>
  </section>

  <section id="page-stations" class="page-section<%= "stations".equals(requestedSection) ? " active" : "" %>">
    <div class="content-container">
      <header class="page-header">
        <div>
          <h2 class="page-title">Stations</h2>
          <p class="page-subtitle">Add or remove station records used across routes, schedules, and reservations.</p>
        </div>
        <div class="page-header-actions">
          <button class="btn btn-primary btn-lg" type="button" onclick="togglePanel('addStationPanel')"><span class="material-symbols-outlined">add</span>Add Station</button>
        </div>
      </header>

      <% if ("stations".equals(requestedSection)) { %>
        <% if (adminError != null) { %><div class="staff-alert staff-alert-error"><%= escapeHtml(adminError) %></div><% }
           else if (adminNotice != null) { %><div class="staff-alert staff-alert-success"><%= escapeHtml(adminNotice) %></div><% } %>
      <% } %>

      <div class="card" id="addStationPanel" style="display:none;">
        <div class="card-header-block">
          <h4 class="card-heading">Add New Station</h4>
          <form method="post" action="admin.jsp" class="staff-form">
            <input type="hidden" name="formAction" value="addStation">
            <div class="staff-form-grid">
              <div class="filter-group"><span>Name</span><input class="text-input" type="text" name="stationName" required></div>
              <div class="filter-group"><span>City</span><input class="text-input" type="text" name="stationCity" required></div>
              <div class="filter-group"><span>State</span><input class="text-input" type="text" name="stationState" required></div>
            </div>
            <div style="margin-top:var(--space-md); display:flex; gap:var(--space-sm);">
              <button type="submit" class="btn btn-primary">Save Station</button>
              <button type="button" class="btn btn-outline" onclick="togglePanel('addStationPanel')">Cancel</button>
            </div>
          </form>
        </div>
      </div>

      <section class="card">
        <div class="table-toolbar">
          <div class="search-box" style="max-width:448px;">
            <input type="text" id="station-search" placeholder="Search station name, city, or state...">
          </div>
        </div>
        <div class="table-wrap">
          <table class="data-table" id="station-table">
            <thead>
              <tr>
                <th>Name</th>
                <th>City</th>
                <th>State</th>
                <th class="text-right">Actions</th>
              </tr>
            </thead>
            <tbody>
              <% if (stationList.isEmpty()) { %>
              <tr><td colspan="4" style="text-align:center; padding:32px; color:var(--color-secondary);">No stations found.</td></tr>
              <% } %>
              <% for (String[] station : stationList) { %>
              <tr>
                <td><%= escapeHtml(station[1]) %></td>
                <td><%= escapeHtml(station[2]) %></td>
                <td><%= escapeHtml(station[3]) %></td>
                <td class="text-right">
                  <form method="post" action="admin.jsp" style="display:inline;" onsubmit="return confirm('Remove this station? This will fail if it is still used by a line, schedule, or reservation.');">
                    <input type="hidden" name="formAction" value="deleteStation">
                    <input type="hidden" name="stationId" value="<%= station[0] %>">
                    <button class="icon-btn danger" title="Delete" type="submit"><span class="material-symbols-outlined">delete</span></button>
                  </form>
                </td>
              </tr>
              <% } %>
            </tbody>
          </table>
        </div>
        <div class="pagination">
          <span><%= stationList.size() %> station<%= stationList.size() == 1 ? "" : "s" %></span>
        </div>
      </section>
    </div>
  </section>

  <%
      List<String[]> lineOptions = new ArrayList<String[]>();
      List<String[]> scheduleList = new ArrayList<String[]>();
      SimpleDateFormat schedDisplayFmt = new SimpleDateFormat("MMM d, yyyy h:mm a");
      SimpleDateFormat schedInputFmt = new SimpleDateFormat("yyyy-MM-dd'T'HH:mm");

      Connection scConn = null;
      Statement scStmt = null;
      ResultSet scRs = null;
      try {
          String url = "jdbc:mysql://db:3306/train_reservation";
          Class.forName("com.mysql.jdbc.Driver").newInstance();
          scConn = DriverManager.getConnection(url, "root", "rootpassword");
          scStmt = scConn.createStatement();

          scRs = scStmt.executeQuery("SELECT transit_line_id, line_name FROM TransitLine ORDER BY line_name");
          while (scRs.next()) {
              lineOptions.add(new String[] { scRs.getString("transit_line_id"), scRs.getString("line_name") });
          }
          scRs.close();

          scRs = scStmt.executeQuery(
              "SELECT s.schedule_id, tl.line_name, os.name AS origin_name, ds.name AS dest_name, " +
              "s.departure_datetime, s.arrival_datetime, tl.base_fare " +
              "FROM Schedule s " +
              "JOIN TransitLine tl ON s.transit_line_id = tl.transit_line_id " +
              "JOIN Station os ON s.origin_station_id = os.station_id " +
              "JOIN Station ds ON s.dest_station_id = ds.station_id " +
              "ORDER BY s.departure_datetime DESC LIMIT 50"
          );
          while (scRs.next()) {
              scheduleList.add(new String[] {
                  scRs.getString("schedule_id"), scRs.getString("line_name"),
                  scRs.getString("origin_name"), scRs.getString("dest_name"),
                  schedDisplayFmt.format(scRs.getTimestamp("departure_datetime")),
                  schedDisplayFmt.format(scRs.getTimestamp("arrival_datetime")),
                  scRs.getString("base_fare"),
                  schedInputFmt.format(scRs.getTimestamp("departure_datetime")),
                  schedInputFmt.format(scRs.getTimestamp("arrival_datetime"))
              });
          }
      } catch (Exception e) {
          if (adminError == null) { adminError = "Could not load schedules: " + e.getMessage(); }
      } finally {
          if (scRs != null)   try { scRs.close(); }   catch (Exception e) {}
          if (scStmt != null) try { scStmt.close(); } catch (Exception e) {}
          if (scConn != null) try { scConn.close(); } catch (Exception e) {}
      }
  %>
  <%
      String stopScheduleId = request.getParameter("stopScheduleId");
      boolean hasStopSchedule = stopScheduleId != null && stopScheduleId.length() > 0;
      List<String[]> stopScheduleOptions = new ArrayList<String[]>();
      List<String[]> stopStationOptions = new ArrayList<String[]>();
      List<String[]> stopsForSchedule = new ArrayList<String[]>();

      Connection stopConn = null;
      Statement stopStmt = null;
      PreparedStatement stopPstmt = null;
      ResultSet stopRs = null;
      SimpleDateFormat stopListFmt = new SimpleDateFormat("MMM d, yyyy h:mm a");
      SimpleDateFormat stopInputFmt = new SimpleDateFormat("yyyy-MM-dd'T'HH:mm");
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

          stopRs = stopStmt.executeQuery("SELECT station_id, name, city FROM Station ORDER BY name");
          while (stopRs.next()) {
              stopStationOptions.add(new String[] { stopRs.getString("station_id"), stopRs.getString("name"), stopRs.getString("city") });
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
          if (adminError == null) { adminError = "Could not load stops: " + e.getMessage(); }
      } finally {
          if (stopRs != null)    try { stopRs.close(); }    catch (Exception e) {}
          if (stopPstmt != null) try { stopPstmt.close(); } catch (Exception e) {}
          if (stopStmt != null)  try { stopStmt.close(); }  catch (Exception e) {}
          if (stopConn != null)  try { stopConn.close(); }  catch (Exception e) {}
      }
  %>
  <section id="page-schedules" class="page-section<%= "schedules".equals(requestedSection) ? " active" : "" %>">
    <div class="content-container">
      <header class="page-header">
        <div>
          <h2 class="page-title">Schedules Management</h2>
          <p class="page-subtitle">Configure and monitor system-wide railway timetables and fare structures.</p>
        </div>
        <div class="page-header-actions">
          <button class="btn btn-primary btn-lg" type="button" onclick="togglePanel('addSchedulePanel')"><span class="material-symbols-outlined">add</span>New Schedule</button>
        </div>
      </header>

      <% if ("schedules".equals(requestedSection)) { %>
        <% if (adminError != null) { %><div class="staff-alert staff-alert-error"><%= escapeHtml(adminError) %></div><% }
           else if (adminNotice != null) { %><div class="staff-alert staff-alert-success"><%= escapeHtml(adminNotice) %></div><% } %>
      <% } %>

      <div class="card" id="addSchedulePanel" style="display:none;">
        <div class="card-header-block">
          <h4 class="card-heading">New Schedule</h4>
          <form method="post" action="admin.jsp" class="staff-form">
            <input type="hidden" name="formAction" value="addSchedule">
            <p class="card-subtext" style="margin-bottom:8px;">Origin and destination are taken from the transit line. If the train ID doesn't exist yet it will be created.</p>
            <div class="staff-form-grid">
              <div class="filter-group"><span>Train ID (1000-9999)</span><input class="text-input" type="number" min="1000" max="9999" name="trainId" required></div>
              <div class="filter-group">
                <span>Transit Line</span>
                <select class="select" name="transitLineId" required>
                  <option value="">Choose a line...</option>
                  <% for (String[] line : lineOptions) { %>
                    <option value="<%= line[0] %>"><%= escapeHtml(line[1]) %></option>
                  <% } %>
                </select>
              </div>
              <div class="filter-group"><span>Departure</span><input class="text-input" type="datetime-local" name="departure" required></div>
              <div class="filter-group"><span>Arrival</span><input class="text-input" type="datetime-local" name="arrival" required></div>
            </div>
            <div style="margin-top:var(--space-md); display:flex; gap:var(--space-sm);">
              <button type="submit" class="btn btn-primary">Save Schedule</button>
              <button type="button" class="btn btn-outline" onclick="togglePanel('addSchedulePanel')">Cancel</button>
            </div>
          </form>
        </div>
      </div>

      <section class="card">
        <div class="table-wrap">
          <table class="data-table">
            <thead>
              <tr>
                <th>Line / Route</th>
                <th>Departure</th>
                <th>Arrival</th>
                <th>Base Fare</th>
                <th class="text-right">Actions</th>
              </tr>
            </thead>
            <tbody>
              <% if (scheduleList.isEmpty()) { %>
              <tr><td colspan="5" style="text-align:center; padding:32px; color:var(--color-secondary);">No schedules yet. Use "New Schedule" to create one.</td></tr>
              <% } %>
              <% int schedIdx = 0;
                 for (String[] sc : scheduleList) { %>
              <tr>
                <td><div class="person-name"><%= escapeHtml(sc[1]) %></div><div class="person-sub"><%= escapeHtml(sc[2]) %> &rarr; <%= escapeHtml(sc[3]) %></div></td>
                <td><%= sc[4] %></td>
                <td><%= sc[5] %></td>
                <td><strong>$<%= sc[6] %></strong></td>
                <td class="cell-actions">
                  <button class="icon-btn" title="Edit" type="button" onclick="togglePanel('editSched-<%= schedIdx %>')"><span class="material-symbols-outlined">edit</span></button>
                  <form method="post" action="admin.jsp" style="display:inline;" onsubmit="return confirm('Remove this schedule?');">
                    <input type="hidden" name="formAction" value="deleteSchedule">
                    <input type="hidden" name="scheduleId" value="<%= sc[0] %>">
                    <button class="icon-btn danger" title="Delete" type="submit"><span class="material-symbols-outlined">delete</span></button>
                  </form>
                </td>
              </tr>
              <tr id="editSched-<%= schedIdx %>" style="display:none;">
                <td colspan="5">
                  <form method="post" action="admin.jsp" class="staff-form">
                    <input type="hidden" name="formAction" value="editSchedule">
                    <input type="hidden" name="scheduleId" value="<%= sc[0] %>">
                    <div class="staff-form-grid">
                      <div class="filter-group"><span>Departure</span><input class="text-input" type="datetime-local" name="departure" value="<%= sc[7] %>" required></div>
                      <div class="filter-group"><span>Arrival</span><input class="text-input" type="datetime-local" name="arrival" value="<%= sc[8] %>" required></div>
                    </div>
                    <div style="margin-top:var(--space-md); display:flex; gap:var(--space-sm);">
                      <button type="submit" class="btn btn-primary">Save Changes</button>
                      <button type="button" class="btn btn-outline" onclick="togglePanel('editSched-<%= schedIdx %>')">Cancel</button>
                    </div>
                  </form>
                </td>
              </tr>
              <% schedIdx++; } %>
            </tbody>
          </table>
        </div>
        <div class="pagination">
          <span><%= scheduleList.size() %> schedule<%= scheduleList.size() == 1 ? "" : "s" %> (most recent 50)</span>
        </div>
      </section>

      <section class="card">
        <div class="card-header">
          <div>
            <h4 class="card-heading">Manage Stops</h4>
            <p class="card-subtext">Pick a schedule to view, add, or remove the stations it stops at, in order.</p>
          </div>
          <form method="get" action="admin.jsp" class="report-filters">
            <input type="hidden" name="section" value="schedules">
            <select class="select" name="stopScheduleId" required>
              <option value="">Select Schedule</option>
              <% for (String[] sso : stopScheduleOptions) { %>
                <option value="<%= sso[0] %>" <%= sso[0].equals(stopScheduleId) ? "selected" : "" %>><%= escapeHtml(sso[1]) %></option>
              <% } %>
            </select>
            <button class="btn btn-primary" type="submit">Load Stops</button>
          </form>
        </div>

        <% if (hasStopSchedule) { %>
        <div class="table-wrap">
          <table class="data-table">
            <thead><tr><th>Order</th><th>Station</th><th>Arrival</th><th>Departure</th><th class="text-right">Actions</th></tr></thead>
            <tbody>
              <% if (stopsForSchedule.isEmpty()) { %>
                <tr><td colspan="5" style="text-align:center; padding:32px; color:var(--color-secondary);">No stops added for this schedule yet. Add the origin, each intermediate stop, and the destination below, in order.</td></tr>
              <% } else { for (String[] sfs : stopsForSchedule) { %>
                <tr>
                  <td><%= sfs[2] %></td>
                  <td><%= escapeHtml(sfs[1]) %></td>
                  <td><%= sfs[3] %></td>
                  <td><%= sfs[4] %></td>
                  <td class="text-right">
                    <form method="post" action="admin.jsp" style="display:inline;" onsubmit="return confirm('Remove this stop?');">
                      <input type="hidden" name="formAction" value="deleteStop">
                      <input type="hidden" name="stopScheduleId" value="<%= stopScheduleId %>">
                      <input type="hidden" name="stopStationId" value="<%= sfs[0] %>">
                      <button class="icon-btn" type="submit" title="Remove stop"><span class="material-symbols-outlined">delete</span></button>
                    </form>
                  </td>
                </tr>
              <% } } %>
            </tbody>
          </table>
        </div>

        <div class="filter-group" style="margin:16px; display:flex; flex-wrap:wrap; gap:12px; align-items:flex-end;">
          <form method="post" action="admin.jsp" style="display:flex; flex-wrap:wrap; gap:12px; align-items:flex-end;">
            <input type="hidden" name="formAction" value="addStop">
            <input type="hidden" name="stopScheduleId" value="<%= stopScheduleId %>">
            <div>
              <span>Station</span><br>
              <select class="select" name="stopStationId" required>
                <option value="">Choose a station...</option>
                <% for (String[] sso2 : stopStationOptions) { %>
                  <option value="<%= sso2[0] %>"><%= escapeHtml(sso2[1]) %>, <%= escapeHtml(sso2[2]) %></option>
                <% } %>
              </select>
            </div>
            <div>
              <span>Order</span><br>
              <input class="text-input" type="number" name="stopOrder" min="1" style="width:80px;" required>
            </div>
            <div>
              <span>Arrival</span><br>
              <input class="text-input" type="datetime-local" name="stopArrival">
            </div>
            <div>
              <span>Departure</span><br>
              <input class="text-input" type="datetime-local" name="stopDeparture">
            </div>
            <button class="btn btn-primary" type="submit">Add Stop</button>
          </form>
        </div>
        <p style="padding:0 16px 16px; color:var(--color-secondary); font-size:13px;">
          Add every stop in travel order, starting with the origin (order 1, departure only) through the destination (arrival only). Fares shown to customers are split evenly across the segments between stops.
        </p>
        <% } %>
      </section>
    </div>
  </section>
  <%
      List<String[]> customerList = new ArrayList<String[]>();
      List<String[]> queryList = new ArrayList<String[]>();
      SimpleDateFormat custDateFmt = new SimpleDateFormat("MMM d, yyyy");

      Connection custConn = null;
      Statement custStmt = null;
      ResultSet custRs = null;
      try {
          String url = "jdbc:mysql://db:3306/train_reservation";
          Class.forName("com.mysql.jdbc.Driver").newInstance();
          custConn = DriverManager.getConnection(url, "root", "rootpassword");
          custStmt = custConn.createStatement();

          custRs = custStmt.executeQuery(
              "SELECT u.username, u.firstname, u.lastname, u.email, " +
              "(SELECT COUNT(*) FROM Reservation r WHERE r.username = u.username) AS reservation_count " +
              "FROM User u WHERE u.type = 'u' ORDER BY u.lastname, u.firstname LIMIT 50"
          );
          while (custRs.next()) {
              customerList.add(new String[] {
                  custRs.getString("username"), custRs.getString("firstname"), custRs.getString("lastname"),
                  custRs.getString("email"), custRs.getString("reservation_count")
              });
          }
          custRs.close();

          custRs = custStmt.executeQuery(
              "SELECT q.question_id, u.firstname, u.lastname, u.username, q.question_text, q.asked_at " +
              "FROM Question q JOIN User u ON q.customer_username = u.username " +
              "WHERE q.answer_text IS NULL ORDER BY q.asked_at ASC LIMIT 20"
          );
          while (custRs.next()) {
              queryList.add(new String[] {
                  custRs.getString("question_id"), custRs.getString("firstname"), custRs.getString("lastname"),
                  custRs.getString("username"), custRs.getString("question_text"),
                  custDateFmt.format(custRs.getTimestamp("asked_at"))
              });
          }
      } catch (Exception e) {
          if (adminError == null) { adminError = "Could not load customers: " + e.getMessage(); }
      } finally {
          if (custRs != null)   try { custRs.close(); }   catch (Exception e) {}
          if (custStmt != null) try { custStmt.close(); } catch (Exception e) {}
          if (custConn != null) try { custConn.close(); } catch (Exception e) {}
      }
  %>
  <section id="page-customers" class="page-section<%= "customers".equals(requestedSection) ? " active" : "" %>">
    <div class="content-container">
      <div class="page-header" style="margin-bottom:var(--space-md);">
        <div>
          <h2 class="page-title" style="font-size:24px;line-height:32px;">Customer Directory</h2>
          <p class="page-subtitle">View your registered passengers and how many trips they've booked.</p>
        </div>
      </div>

      <% if ("customers".equals(requestedSection)) { %>
        <% if (adminError != null) { %><div class="staff-alert staff-alert-error"><%= escapeHtml(adminError) %></div><% }
           else if (adminNotice != null) { %><div class="staff-alert staff-alert-success"><%= escapeHtml(adminNotice) %></div><% } %>
      <% } %>

      <section class="card mb-lg">
        <div class="table-toolbar">
          <div class="search-box">
            <input type="text" id="customer-search" placeholder="Search by name or email...">
          </div>
        </div>
        <div class="table-wrap">
          <table class="data-table" id="customer-table">
            <thead>
              <tr>
                <th>Customer</th>
                <th>Email Address</th>
                <th class="text-right">Reservations</th>
              </tr>
            </thead>
            <tbody>
              <% if (customerList.isEmpty()) { %>
              <tr><td colspan="3" style="text-align:center; padding:32px; color:var(--color-secondary);">No customers yet.</td></tr>
              <% } %>
              <% for (String[] cust : customerList) {
                   String initials = (cust[1].length() > 0 ? cust[1].substring(0,1) : "") + (cust[2].length() > 0 ? cust[2].substring(0,1) : ""); %>
              <tr>
                <td>
                  <div class="person-cell">
                    <div class="avatar"><%= initials.toUpperCase() %></div>
                    <div><p class="person-name"><%= escapeHtml(cust[1]) %> <%= escapeHtml(cust[2]) %></p><p class="person-sub">@<%= escapeHtml(cust[0]) %></p></div>
                  </div>
                </td>
                <td><%= cust[3] != null ? escapeHtml(cust[3]) : "&mdash;" %></td>
                <td class="text-right"><%= cust[4] %></td>
              </tr>
              <% } %>
            </tbody>
          </table>
        </div>
        <div class="pagination">
          <span><%= customerList.size() %> customer<%= customerList.size() == 1 ? "" : "s" %></span>
        </div>
      </section>

      <div class="page-header" style="margin-bottom:var(--space-md);">
        <div>
          <h2 class="page-title" style="font-size:24px;line-height:32px;">Customer Queries</h2>
          <p class="page-subtitle">Unanswered passenger inquiries, oldest first.</p>
        </div>
      </div>
      <section class="card">
        <div class="table-wrap">
          <table class="data-table">
            <thead>
              <tr>
                <th>Customer</th>
                <th>Question</th>
                <th>Date Asked</th>
                <th class="text-right">Action</th>
              </tr>
            </thead>
            <tbody>
              <% if (queryList.isEmpty()) { %>
              <tr><td colspan="4" style="text-align:center; padding:32px; color:var(--color-secondary);">No open questions right now.</td></tr>
              <% } %>
              <% int queryIdx = 0;
                 for (String[] q : queryList) { %>
              <tr>
                <td><p class="person-name"><%= escapeHtml(q[1]) %> <%= escapeHtml(q[2]) %></p><p class="person-sub">@<%= escapeHtml(q[3]) %></p></td>
                <td style="max-width:320px;"><%= escapeHtml(q[4]) %></td>
                <td><%= q[5] %></td>
                <td class="text-right"><button class="btn btn-primary" type="button" onclick="togglePanel('reply-<%= queryIdx %>')">Reply</button></td>
              </tr>
              <tr id="reply-<%= queryIdx %>" style="display:none;">
                <td colspan="4">
                  <form method="post" action="admin.jsp" class="staff-form">
                    <input type="hidden" name="formAction" value="replyQuery">
                    <input type="hidden" name="questionId" value="<%= q[0] %>">
                    <div class="filter-group grow"><span>Reply to <%= escapeHtml(q[1]) %> <%= escapeHtml(q[2]) %></span>
                      <textarea class="text-input" name="answerText" rows="3" style="width:100%; resize:vertical;" required></textarea>
                    </div>
                    <div style="margin-top:var(--space-md); display:flex; gap:var(--space-sm);">
                      <button type="submit" class="btn btn-primary">Send Reply</button>
                      <button type="button" class="btn btn-outline" onclick="togglePanel('reply-<%= queryIdx %>')">Cancel</button>
                    </div>
                  </form>
                </td>
              </tr>
              <% queryIdx++; } %>
            </tbody>
          </table>
        </div>
      </section>
    </div>
  </section>

  <%
      List<String[]> staffList = new ArrayList<String[]>();
      Connection stfConn = null;
      Statement stfStmt = null;
      ResultSet stfRs = null;
      try {
          String url = "jdbc:mysql://db:3306/train_reservation";
          Class.forName("com.mysql.jdbc.Driver").newInstance();
          stfConn = DriverManager.getConnection(url, "root", "rootpassword");
          stfStmt = stfConn.createStatement();
          stfRs = stfStmt.executeQuery(
              "SELECT username, firstname, lastname, email FROM User WHERE type = 'e' ORDER BY lastname, firstname"
          );
          while (stfRs.next()) {
              staffList.add(new String[] {
                  stfRs.getString("username"), stfRs.getString("firstname"),
                  stfRs.getString("lastname"), stfRs.getString("email")
              });
          }
      } catch (Exception e) {
          if (adminError == null) { adminError = "Could not load staff list: " + e.getMessage(); }
      } finally {
          if (stfRs != null)   try { stfRs.close(); }   catch (Exception e) {}
          if (stfStmt != null) try { stfStmt.close(); } catch (Exception e) {}
          if (stfConn != null) try { stfConn.close(); } catch (Exception e) {}
      }
  %>
  <section id="page-staff" class="page-section<%= "staff".equals(requestedSection) ? " active" : "" %>">
    <div class="content-container">
      <header class="page-header">
        <div>
          <h2 class="page-title">Staff Management</h2>
          <p class="page-subtitle">Manage your team members and their login accounts.</p>
        </div>
      </header>

      <% if ("staff".equals(requestedSection)) { %>
        <% if (adminError != null) { %><div class="staff-alert staff-alert-error"><%= escapeHtml(adminError) %></div><% }
           else if (adminNotice != null) { %><div class="staff-alert staff-alert-success"><%= escapeHtml(adminNotice) %></div><% } %>
      <% } %>

      <div class="card" id="addStaffPanel" style="display:none;">
        <div class="card-header-block">
          <h4 class="card-heading">Add Staff Member</h4>
          <form method="post" action="admin.jsp" class="staff-form">
            <input type="hidden" name="formAction" value="addStaff">
            <div class="staff-form-grid">
              <div class="filter-group"><span>First Name</span><input class="text-input" type="text" name="firstname" required></div>
              <div class="filter-group"><span>Last Name</span><input class="text-input" type="text" name="lastname" required></div>
              <div class="filter-group"><span>Username</span><input class="text-input" type="text" name="username" required></div>
              <div class="filter-group"><span>Password</span><input class="text-input" type="password" name="password" required></div>
              <div class="filter-group"><span>Email</span><input class="text-input" type="email" name="email"></div>
              <div class="filter-group"><span>SSN (9 digits)</span><input class="text-input" type="text" name="ssn" pattern="[0-9]{9}" maxlength="9" title="9 digits, no dashes" required></div>
            </div>
            <div style="margin-top:var(--space-md); display:flex; gap:var(--space-sm);">
              <button type="submit" class="btn btn-primary">Save Staff Member</button>
              <button type="button" class="btn btn-outline" onclick="togglePanel('addStaffPanel')">Cancel</button>
            </div>
          </form>
        </div>
      </div>

      <section class="card">
        <div class="card-header">
          <div>
            <h4 class="card-heading">Staff Management</h4>
            <p class="card-subtext">Representative accounts &amp; permissions.</p>
          </div>
          <button class="btn btn-primary btn-lg" type="button" onclick="togglePanel('addStaffPanel')"><span class="material-symbols-outlined">person_add</span>Add Staff Member</button>
        </div>
        <div class="table-wrap">
          <table class="data-table">
            <thead>
              <tr>
                <th>Name</th>
                <th>Username</th>
                <th>Email</th>
                <th class="text-right">Actions</th>
              </tr>
            </thead>
            <tbody>
              <% if (staffList.isEmpty()) { %>
              <tr><td colspan="4" style="text-align:center; padding:32px; color:var(--color-secondary);">No staff members yet. Use "Add Staff Member" to create one.</td></tr>
              <% } %>
              <% int staffIdx = 0;
                 for (String[] staffMember : staffList) { %>
              <tr>
                <td><p class="person-name"><%= escapeHtml(staffMember[1]) %> <%= escapeHtml(staffMember[2]) %></p></td>
                <td>@<%= escapeHtml(staffMember[0]) %></td>
                <td><%= staffMember[3] != null ? escapeHtml(staffMember[3]) : "&mdash;" %></td>
                <td class="cell-actions">
                  <button class="icon-btn" title="Edit" type="button" onclick="togglePanel('editStaff-<%= staffIdx %>')"><span class="material-symbols-outlined">edit</span></button>
                  <form method="post" action="admin.jsp" style="display:inline;" onsubmit="return confirm('Remove this staff member?');">
                    <input type="hidden" name="formAction" value="deleteStaff">
                    <input type="hidden" name="username" value="<%= escapeHtml(staffMember[0]) %>">
                    <button class="icon-btn danger" title="Delete" type="submit"><span class="material-symbols-outlined">delete</span></button>
                  </form>
                </td>
              </tr>
              <tr id="editStaff-<%= staffIdx %>" style="display:none;">
                <td colspan="4">
                  <form method="post" action="admin.jsp" class="staff-form">
                    <input type="hidden" name="formAction" value="editStaff">
                    <input type="hidden" name="username" value="<%= escapeHtml(staffMember[0]) %>">
                    <div class="staff-form-grid">
                      <div class="filter-group"><span>First Name</span><input class="text-input" type="text" name="firstname" value="<%= escapeHtml(staffMember[1]) %>" required></div>
                      <div class="filter-group"><span>Last Name</span><input class="text-input" type="text" name="lastname" value="<%= escapeHtml(staffMember[2]) %>" required></div>
                      <div class="filter-group"><span>Email</span><input class="text-input" type="email" name="email" value="<%= staffMember[3] != null ? escapeHtml(staffMember[3]) : "" %>"></div>
                      <div class="filter-group"><span>New Password</span><input class="text-input" type="password" name="password" placeholder="Leave blank to keep current"></div>
                    </div>
                    <div style="margin-top:var(--space-md); display:flex; gap:var(--space-sm);">
                      <button type="submit" class="btn btn-primary">Save Changes</button>
                      <button type="button" class="btn btn-outline" onclick="togglePanel('editStaff-<%= staffIdx %>')">Cancel</button>
                    </div>
                  </form>
                </td>
              </tr>
              <% staffIdx++; } %>
            </tbody>
          </table>
        </div>
        <div class="pagination">
          <span><%= staffList.size() %> staff member<%= staffList.size() == 1 ? "" : "s" %></span>
        </div>
      </section>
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

          faqRs = faqStmt.executeQuery(
              "SELECT faq_id, question_text, answer_text, asked_at FROM FAQ " +
              "ORDER BY asked_at DESC LIMIT 30"
          );
          while (faqRs.next()) {
              faqList.add(new String[] {
                faqRs.getString("faq_id"), faqRs.getString("question_text"),
                  faqRs.getString("answer_text"), faqDateFmt.format(faqRs.getTimestamp("asked_at"))
              });
          }
      } catch (Exception e) {
          if (adminError == null) { adminError = "Could not load FAQs: " + e.getMessage(); }
      } finally {
          if (faqRs != null)   try { faqRs.close(); }   catch (Exception e) {}
          if (faqStmt != null) try { faqStmt.close(); } catch (Exception e) {}
          if (faqConn != null) try { faqConn.close(); } catch (Exception e) {}
      }
  %>
  <section id="page-faq" class="page-section<%= "faq".equals(requestedSection) ? " active" : "" %>">
    <div class="content-container">
      <header class="page-header">
        <div>
          <h2 class="page-title">FAQ Management</h2>
          <p class="page-subtitle">Published answers that can be managed separately from customer support tickets.</p>
        </div>
        <button class="btn btn-primary btn-lg" type="button" onclick="togglePanel('addFaqPanel')"><span class="material-symbols-outlined">add</span>Add New FAQ</button>
      </header>

      <% if ("faq".equals(requestedSection)) { %>
        <% if (adminError != null) { %><div class="staff-alert staff-alert-error"><%= escapeHtml(adminError) %></div><% }
           else if (adminNotice != null) { %><div class="staff-alert staff-alert-success"><%= escapeHtml(adminNotice) %></div><% } %>
      <% } %>

      <div class="card" id="addFaqPanel" style="display:none;">
        <div class="card-header-block">
          <h4 class="card-heading">Add New FAQ</h4>
          <form method="post" action="admin.jsp" class="staff-form">
            <input type="hidden" name="formAction" value="addFaq">
            <div class="filter-group" style="margin-bottom:12px;"><span>Question</span><textarea class="text-input" name="questionText" rows="2" style="width:100%; resize:vertical;" required></textarea></div>
            <div class="filter-group"><span>Answer</span><textarea class="text-input" name="answerText" rows="3" style="width:100%; resize:vertical;" required></textarea></div>
            <div style="margin-top:var(--space-md); display:flex; gap:var(--space-sm);">
              <button type="submit" class="btn btn-primary">Save FAQ</button>
              <button type="button" class="btn btn-outline" onclick="togglePanel('addFaqPanel')">Cancel</button>
            </div>
          </form>
        </div>
      </div>

      <section class="card">
        <div class="table-toolbar">
          <div class="search-box" style="max-width:448px;">
            <input type="text" id="faq-search" placeholder="Search questions or keywords...">
          </div>
        </div>
        <div class="table-wrap">
          <table class="data-table" id="faq-table">
            <thead>
              <tr>
                <th>Question</th>
                <th class="text-right">Last Updated</th>
                <th class="text-center">Actions</th>
              </tr>
            </thead>
            <tbody>
              <% if (faqList.isEmpty()) { %>
              <tr><td colspan="3" style="text-align:center; padding:32px; color:var(--color-secondary);">No answered questions yet.</td></tr>
              <% } %>
              <% int faqIdx = 0;
                 for (String[] faq : faqList) { %>
              <tr>
                <td>
                  <p class="faq-question"><%= escapeHtml(faq[1]) %></p>
                  <p class="faq-answer"><%= escapeHtml(faq[2]) %></p>
                </td>
                <td class="text-right"><%= faq[3] %></td>
                <td class="text-center">
                  <div class="cell-actions" style="justify-content:center;">
                    <button class="icon-btn" title="Edit" type="button" onclick="togglePanel('editFaq-<%= faqIdx %>')"><span class="material-symbols-outlined">edit</span></button>
                    <form method="post" action="admin.jsp" style="display:inline;" onsubmit="return confirm('Remove this FAQ?');">
                      <input type="hidden" name="formAction" value="deleteFaq">
                      <input type="hidden" name="faqId" value="<%= faq[0] %>">
                      <button class="icon-btn danger" title="Delete" type="submit"><span class="material-symbols-outlined">delete</span></button>
                    </form>
                  </div>
                </td>
              </tr>
              <tr id="editFaq-<%= faqIdx %>" style="display:none;">
                <td colspan="3">
                  <form method="post" action="admin.jsp" class="staff-form">
                    <input type="hidden" name="formAction" value="editFaq">
                    <input type="hidden" name="faqId" value="<%= faq[0] %>">
                    <div class="filter-group grow">
                      <span>Answer to &ldquo;<%= escapeHtml(faq[1]) %>&rdquo;</span>
                      <textarea class="text-input" name="answerText" rows="3" style="width:100%; resize:vertical;" required><%= escapeHtml(faq[2]) %></textarea>
                    </div>
                    <div style="margin-top:var(--space-md); display:flex; gap:var(--space-sm);">
                      <button type="submit" class="btn btn-primary">Save Changes</button>
                      <button type="button" class="btn btn-outline" onclick="togglePanel('editFaq-<%= faqIdx %>')">Cancel</button>
                    </div>
                  </form>
                </td>
              </tr>
              <% faqIdx++; } %>
            </tbody>
          </table>
        </div>
        <div class="pagination">
          <span><%= faqList.size() %> FAQ<%= faqList.size() == 1 ? "" : "s" %></span>
        </div>
      </section>
    </div>
  </section>

  <%
      List<String[]> revenueByLine = new ArrayList<String[]>();
      List<String[]> revenueByCustomer = new ArrayList<String[]>();
      String resvLineFilter = request.getParameter("resvLine");
      String resvCustomerFilter = request.getParameter("resvCustomer");
      List<String[]> resvByLineResults = new ArrayList<String[]>();
      List<String[]> resvByCustomerResults = new ArrayList<String[]>();

      Connection repConn = null;
      Statement repStmt = null;
      PreparedStatement repPstmt = null;
      ResultSet repRs = null;
      try {
          String url = "jdbc:mysql://db:3306/train_reservation";
          Class.forName("com.mysql.jdbc.Driver").newInstance();
          repConn = DriverManager.getConnection(url, "root", "rootpassword");
          repStmt = repConn.createStatement();

          repRs = repStmt.executeQuery(
              "SELECT tl.line_name, COUNT(r.reservation_num) AS cnt, COALESCE(SUM(r.total_fare), 0) AS revenue " +
              "FROM TransitLine tl " +
              "LEFT JOIN Schedule s ON s.transit_line_id = tl.transit_line_id " +
              "LEFT JOIN Reservation r ON r.schedule_id = s.schedule_id AND r.status = 'active' " +
              "GROUP BY tl.transit_line_id, tl.line_name " +
              "ORDER BY revenue DESC"
          );
          while (repRs.next()) {
              revenueByLine.add(new String[] {
                  repRs.getString("line_name"), repRs.getString("cnt"),
                  String.format("%,.2f", repRs.getBigDecimal("revenue"))
              });
          }
          repRs.close();

          repRs = repStmt.executeQuery(
              "SELECT u.firstname, u.lastname, COUNT(r.reservation_num) AS cnt, COALESCE(SUM(r.total_fare), 0) AS revenue " +
              "FROM User u " +
              "LEFT JOIN Reservation r ON r.username = u.username AND r.status = 'active' " +
              "WHERE u.type = 'u' " +
              "GROUP BY u.username, u.firstname, u.lastname " +
              "ORDER BY revenue DESC LIMIT 200"
          );
          while (repRs.next()) {
              revenueByCustomer.add(new String[] {
                  repRs.getString("firstname"), repRs.getString("lastname"), repRs.getString("cnt"),
                  String.format("%,.2f", repRs.getBigDecimal("revenue"))
              });
          }
          repRs.close();

          if (resvLineFilter != null && resvLineFilter.length() > 0) {
              repPstmt = repConn.prepareStatement(
                  "SELECT r.reservation_num, u.firstname, u.lastname, r.status, r.total_fare, s.departure_datetime " +
                  "FROM Reservation r " +
                  "JOIN User u ON r.username = u.username " +
                  "JOIN Schedule s ON r.schedule_id = s.schedule_id " +
                  "WHERE s.transit_line_id = ? " +
                  "ORDER BY s.departure_datetime DESC"
              );
              repPstmt.setString(1, resvLineFilter);
              repRs = repPstmt.executeQuery();
              SimpleDateFormat repDateFmt = new SimpleDateFormat("MMM d, yyyy h:mm a");
              while (repRs.next()) {
                  Timestamp repDep = repRs.getTimestamp("departure_datetime");
                  resvByLineResults.add(new String[] {
                      repRs.getString("reservation_num"), repRs.getString("firstname"), repRs.getString("lastname"),
                      repRs.getString("status"), repRs.getString("total_fare"),
                      repDep == null ? "" : repDateFmt.format(repDep)
                  });
              }
              repRs.close();
              repPstmt.close();
          }

          if (resvCustomerFilter != null && resvCustomerFilter.length() > 0) {
              repPstmt = repConn.prepareStatement(
                  "SELECT r.reservation_num, tl.line_name, r.status, r.total_fare, s.departure_datetime " +
                  "FROM Reservation r " +
                  "JOIN Schedule s ON r.schedule_id = s.schedule_id " +
                  "JOIN TransitLine tl ON s.transit_line_id = tl.transit_line_id " +
                  "WHERE r.username = ? " +
                  "ORDER BY s.departure_datetime DESC"
              );
              repPstmt.setString(1, resvCustomerFilter);
              repRs = repPstmt.executeQuery();
              SimpleDateFormat repDateFmt2 = new SimpleDateFormat("MMM d, yyyy h:mm a");
              while (repRs.next()) {
                  Timestamp repDep2 = repRs.getTimestamp("departure_datetime");
                  resvByCustomerResults.add(new String[] {
                      repRs.getString("reservation_num"), repRs.getString("line_name"),
                      repRs.getString("status"), repRs.getString("total_fare"),
                      repDep2 == null ? "" : repDateFmt2.format(repDep2)
                  });
              }
              repRs.close();
              repPstmt.close();
          }
      } catch (Exception e) {
          if (adminError == null) { adminError = "Could not load reports: " + e.getMessage(); }
      } finally {
          if (repRs != null)    try { repRs.close(); }    catch (Exception e) {}
          if (repPstmt != null) try { repPstmt.close(); } catch (Exception e) {}
          if (repStmt != null)  try { repStmt.close(); }  catch (Exception e) {}
          if (repConn != null)  try { repConn.close(); }  catch (Exception e) {}
      }
  %>
  <section id="page-reports" class="page-section<%= "reports".equals(requestedSection) ? " active" : "" %>">
    <div class="content-container">
      <header class="page-header">
        <div>
          <h2 class="page-title">Reports</h2>
          <p class="page-subtitle">Revenue and reservation breakdowns by transit line and by customer.</p>
        </div>
      </header>

      <% if ("reports".equals(requestedSection)) { %>
        <% if (adminError != null) { %><div class="staff-alert staff-alert-error"><%= escapeHtml(adminError) %></div><% }
           else if (adminNotice != null) { %><div class="staff-alert staff-alert-success"><%= escapeHtml(adminNotice) %></div><% } %>
      <% } %>

      <section class="card">
        <div class="card-header-block">
          <h4 class="card-heading">Revenue by Transit Line</h4>
          <p class="card-subtext">Active-reservation revenue for every line, highest first.</p>
        </div>
        <div class="table-wrap">
          <table class="data-table">
            <thead><tr><th>Line</th><th>Reservations</th><th class="text-right">Revenue</th></tr></thead>
            <tbody>
              <% if (revenueByLine.isEmpty()) { %>
                <tr><td colspan="3" style="text-align:center; padding:32px; color:var(--color-secondary);">No transit lines yet.</td></tr>
              <% } else { for (String[] rl : revenueByLine) { %>
                <tr>
                  <td><%= escapeHtml(rl[0]) %></td>
                  <td><%= rl[1] %></td>
                  <td class="text-right"><strong>$<%= rl[2] %></strong></td>
                </tr>
              <% } } %>
            </tbody>
          </table>
        </div>
      </section>

      <section class="card">
        <div class="card-header-block">
          <h4 class="card-heading">Revenue by Customer</h4>
          <p class="card-subtext">Active-reservation revenue for every customer, highest first.</p>
        </div>
        <div class="table-wrap">
          <table class="data-table">
            <thead><tr><th>Customer</th><th>Reservations</th><th class="text-right">Revenue</th></tr></thead>
            <tbody>
              <% if (revenueByCustomer.isEmpty()) { %>
                <tr><td colspan="3" style="text-align:center; padding:32px; color:var(--color-secondary);">No customers yet.</td></tr>
              <% } else { for (String[] rc : revenueByCustomer) { %>
                <tr>
                  <td><%= escapeHtml(rc[0]) %> <%= escapeHtml(rc[1]) %></td>
                  <td><%= rc[2] %></td>
                  <td class="text-right"><strong>$<%= rc[3] %></strong></td>
                </tr>
              <% } } %>
            </tbody>
          </table>
        </div>
      </section>

      <section class="card">
        <div class="card-header">
          <div>
            <h4 class="card-heading">Reservations by Transit Line</h4>
            <p class="card-subtext">Choose a line to list its individual reservations.</p>
          </div>
          <form method="get" action="admin.jsp" class="report-filters">
            <input type="hidden" name="section" value="reports">
            <select class="select" name="resvLine" required>
              <option value="">Select Line</option>
              <% for (String[] line : dashLines) { %>
                <option value="<%= line[0] %>" <%= line[0].equals(resvLineFilter) ? "selected" : "" %>><%= escapeHtml(line[1]) %></option>
              <% } %>
            </select>
            <button class="btn btn-primary" type="submit">View Reservations</button>
          </form>
        </div>
        <% if (resvLineFilter != null && resvLineFilter.length() > 0) { %>
        <div class="table-wrap">
          <table class="data-table">
            <thead><tr><th>Reservation #</th><th>Customer</th><th>Departure</th><th>Status</th><th class="text-right">Fare</th></tr></thead>
            <tbody>
              <% if (resvByLineResults.isEmpty()) { %>
                <tr><td colspan="5" style="text-align:center; padding:32px; color:var(--color-secondary);">No reservations for this line yet.</td></tr>
              <% } else { for (String[] rr : resvByLineResults) { boolean rrActive = "active".equals(rr[3]); %>
                <tr>
                  <td>#RES-<%= rr[0] %></td>
                  <td><%= escapeHtml(rr[1]) %> <%= escapeHtml(rr[2]) %></td>
                  <td><%= rr[5] %></td>
                  <td><span class="badge <%= rrActive ? "badge-success" : "badge-neutral" %>"><%= rrActive ? "Confirmed" : "Cancelled" %></span></td>
                  <td class="text-right">$<%= rr[4] %></td>
                </tr>
              <% } } %>
            </tbody>
          </table>
        </div>
        <% } %>
      </section>

      <section class="card">
        <div class="card-header">
          <div>
            <h4 class="card-heading">Reservations by Customer</h4>
            <p class="card-subtext">Choose a customer to list their individual reservations.</p>
          </div>
          <form method="get" action="admin.jsp" class="report-filters">
            <input type="hidden" name="section" value="reports">
            <select class="select" name="resvCustomer" required>
              <option value="">Select Customer</option>
              <% for (String[] cust : customerList) { %>
                <option value="<%= escapeHtml(cust[0]) %>" <%= cust[0].equals(resvCustomerFilter) ? "selected" : "" %>><%= escapeHtml(cust[1]) %> <%= escapeHtml(cust[2]) %> (@<%= escapeHtml(cust[0]) %>)</option>
              <% } %>
            </select>
            <button class="btn btn-primary" type="submit">View Reservations</button>
          </form>
        </div>
        <% if (resvCustomerFilter != null && resvCustomerFilter.length() > 0) { %>
        <div class="table-wrap">
          <table class="data-table">
            <thead><tr><th>Reservation #</th><th>Line</th><th>Departure</th><th>Status</th><th class="text-right">Fare</th></tr></thead>
            <tbody>
              <% if (resvByCustomerResults.isEmpty()) { %>
                <tr><td colspan="5" style="text-align:center; padding:32px; color:var(--color-secondary);">No reservations for this customer yet.</td></tr>
              <% } else { for (String[] rr : resvByCustomerResults) { boolean rrActive = "active".equals(rr[2]); %>
                <tr>
                  <td>#RES-<%= rr[0] %></td>
                  <td><%= escapeHtml(rr[1]) %></td>
                  <td><%= rr[4] %></td>
                  <td><span class="badge <%= rrActive ? "badge-success" : "badge-neutral" %>"><%= rrActive ? "Confirmed" : "Cancelled" %></span></td>
                  <td class="text-right">$<%= rr[3] %></td>
                </tr>
              <% } } %>
            </tbody>
          </table>
        </div>
        <% } %>
      </section>

    </div>
  </section>

</main>

<script>
document.addEventListener('DOMContentLoaded', () => {
  const navLinks = document.querySelectorAll('.nav-link[data-target]');
  const pageSections = document.querySelectorAll('.page-section');

  navLinks.forEach((link) => {
    link.addEventListener('click', (event) => {
      event.preventDefault();
      const targetId = link.getAttribute('data-target');

      navLinks.forEach((l) => l.classList.remove('active'));
      link.classList.add('active');

      pageSections.forEach((section) => {
        section.classList.toggle('active', section.id === targetId);
      });

      window.scrollTo({ top: 0, behavior: 'instant' });
    });
  });

  function wireTableSearch(inputId, rowSelector) {
    const input = document.getElementById(inputId);
    if (!input) return;
    input.addEventListener('input', (event) => {
      const query = event.target.value.trim().toLowerCase();
      document.querySelectorAll(rowSelector).forEach((row) => {
        row.style.display = row.textContent.toLowerCase().includes(query) ? '' : 'none';
      });
    });
  }
  wireTableSearch('transit-search', '#transit-table tbody tr');
  wireTableSearch('customer-search', '#customer-table tbody tr');
  wireTableSearch('faq-search', '#faq-table tbody tr');
  wireTableSearch('station-search', '#station-table tbody tr');

  document.querySelectorAll('.volume-fill').forEach((bar, index) => {
    const targetWidth = bar.dataset.targetWidth || '0%';
    bar.style.width = '0%';
    setTimeout(() => {
      bar.style.width = targetWidth;
    }, 100 + index * 80);
  });
});

function togglePanel(id) {
  const el = document.getElementById(id);
  if (!el) return;
  const isRow = el.tagName === 'TR';
  const hiddenValue = 'none';
  const visibleValue = isRow ? 'table-row' : 'block';
  el.style.display = (el.style.display === hiddenValue) ? visibleValue : hiddenValue;
}
</script>
</body>
</html>
