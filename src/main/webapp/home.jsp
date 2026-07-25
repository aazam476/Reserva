<%@ page contentType="text/html;charset=UTF-8" language="java" pageEncoding="UTF-8" %>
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
<% request.setAttribute("reservaCurrentPage", "home.jsp"); %>
<%@ include file="authGuard.jsp" %>
<%
    String username  = (String) session.getAttribute("username");
    String firstname = (String) session.getAttribute("firstname");

    String usernameSafe  = (username == null)  ? "" : username.replace("&","&amp;").replace("<","&lt;").replace(">","&gt;").replace("\"","&quot;");
    String firstnameSafe = (firstname == null) ? "" : firstname.replace("&","&amp;").replace("<","&lt;").replace(">","&gt;").replace("\"","&quot;");

    String[] monthNames = {"January","February","March","April","May","June","July","August","September","October","November","December"};

    List<String[]> stationOptions = new ArrayList<String[]>();
    Connection stationConn = null;
    Statement stationStmt = null;
    ResultSet stationRs = null;
    try {
      String url = "jdbc:mysql://db:3306/train_reservation";
      Class.forName("com.mysql.jdbc.Driver").newInstance();
      stationConn = DriverManager.getConnection(url, "root", "rootpassword");
      stationStmt = stationConn.createStatement();
      stationRs = stationStmt.executeQuery("SELECT station_id, name, city FROM Station ORDER BY name, city");
      while (stationRs.next()) {
        stationOptions.add(new String[] {
          stationRs.getString("station_id"), stationRs.getString("name"), stationRs.getString("city")
        });
      }
    } catch (Exception e) {
    } finally {
      if (stationRs != null)   try { stationRs.close(); }   catch (Exception e) {}
      if (stationStmt != null) try { stationStmt.close(); } catch (Exception e) {}
      if (stationConn != null) try { stationConn.close(); } catch (Exception e) {}
    }

    String initialTab = request.getParameter("tab");
    if (initialTab == null || !(initialTab.equals("bookings") || initialTab.equals("support"))) {
        initialTab = "explore";
    }

    String flashMessage = null;
    if ("1".equals(request.getParameter("booked"))) {
        String resNum = request.getParameter("res");
        String resNum2 = request.getParameter("res2");
        if (resNum2 != null) {
            flashMessage = "Round trip booked! Reservations #" + resNum + " (outbound) and #" + resNum2 + " (return) confirmed. Have a great trip!";
        } else {
            flashMessage = (resNum == null) ? "Reservation confirmed. Have a great trip!" : "Reservation #" + resNum + " confirmed. Have a great trip!";
        }
    } else if ("1".equals(request.getParameter("cancelled"))) {
        flashMessage = "Your reservation has been cancelled.";
    } else if ("1".equals(request.getParameter("asked"))) {
        flashMessage = "Your message has been sent to our support team.";
    }

    String fromStationId = request.getParameter("fromStationId");
    String toStationId = request.getParameter("toStationId");
    String travelDate = request.getParameter("travelDate");
    String ticketType = request.getParameter("ticketType");
    if (ticketType == null || !(ticketType.equals("adult") || ticketType.equals("child") || ticketType.equals("senior") || ticketType.equals("disabled"))) {
        ticketType = "adult";
    }
    String sortBy = request.getParameter("sortBy");
    if (sortBy == null || !(sortBy.equals("departure") || sortBy.equals("arrival") || sortBy.equals("fare"))) {
        sortBy = "departure";
    }
    String tripType = request.getParameter("tripType");
    if (tripType == null || !(tripType.equals("oneway") || tripType.equals("roundtrip"))) {
        tripType = "oneway";
    }
    String returnDate = request.getParameter("returnDate");
    String outboundScheduleId = request.getParameter("outboundScheduleId");
    boolean isReturnLegSearch = "roundtrip".equals(tripType) && outboundScheduleId != null && outboundScheduleId.length() > 0;
    String returnDateSafe = (returnDate == null) ? "" : returnDate.replace("&","&amp;").replace("<","&lt;").replace(">","&gt;").replace("\"","&quot;");
    boolean searchPerformed = (fromStationId != null && fromStationId.trim().length() > 0)
                && (toStationId != null && toStationId.trim().length() > 0);

    String fromStationIdSafe = (fromStationId == null) ? "" : fromStationId.replace("&","&amp;").replace("<","&lt;").replace(">","&gt;").replace("\"","&quot;");
    String toStationIdSafe   = (toStationId == null)   ? "" : toStationId.replace("&","&amp;").replace("<","&lt;").replace(">","&gt;").replace("\"","&quot;");
    String travelDateSafe = (travelDate == null) ? "" : travelDate.replace("&","&amp;").replace("<","&lt;").replace(">","&gt;").replace("\"","&quot;");

    String fromStationLabel = "";
    String toStationLabel = "";
    for (String[] station : stationOptions) {
      if (station[0].equals(fromStationId)) {
        fromStationLabel = station[1] + ", " + station[2];
      }
      if (station[0].equals(toStationId)) {
        toStationLabel = station[1] + ", " + station[2];
      }
    }
    String fromStationLabelSafe = fromStationLabel.replace("&","&amp;").replace("<","&lt;").replace(">","&gt;").replace("\"","&quot;");
    String toStationLabelSafe = toStationLabel.replace("&","&amp;").replace("<","&lt;").replace(">","&gt;").replace("\"","&quot;");

    String bookError = null;
    String cancelError = null;
    String questionError = null;

    if ("POST".equalsIgnoreCase(request.getMethod()) && "book".equals(request.getParameter("action"))) {
        String schIdParam = request.getParameter("scheduleId");
        String originIdParam = request.getParameter("originStationId");
        String destIdParam = request.getParameter("destStationId");
        String bookTicketType = request.getParameter("ticketType");

        Connection conn = null;
        PreparedStatement stmt = null;
        PreparedStatement insertStmt = null;
        ResultSet rs = null;
        ResultSet keys = null;

        try {
            if (schIdParam == null || originIdParam == null || destIdParam == null || bookTicketType == null
                    || !(bookTicketType.equals("adult") || bookTicketType.equals("child")
                         || bookTicketType.equals("senior") || bookTicketType.equals("disabled"))) {
                throw new Exception("Missing or invalid booking details.");
            }

            String url = "jdbc:mysql://db:3306/train_reservation";
            Class.forName("com.mysql.jdbc.Driver").newInstance();
            conn = DriverManager.getConnection(url, "root", "rootpassword");

            String fareSql = "SELECT tl.base_fare, td.discount_percent, "
                            + "s.origin_station_id, s.dest_station_id, s.departure_datetime, s.arrival_datetime "
                            + "FROM Schedule s "
                            + "JOIN TransitLine tl ON s.transit_line_id = tl.transit_line_id "
                            + "JOIN TicketDiscount td ON td.ticket_type = ? "
                            + "WHERE s.schedule_id = ? AND s.arrival_datetime >= NOW()";
            stmt = conn.prepareStatement(fareSql);
            stmt.setString(1, bookTicketType);
            stmt.setInt(2, Integer.parseInt(schIdParam));

            rs = stmt.executeQuery();

            if (rs.next()) {
                double baseFare = rs.getDouble("base_fare");
                double discountPercent = rs.getDouble("discount_percent");
                Timestamp schedDeparture = rs.getTimestamp("departure_datetime");
                Timestamp schedArrival = rs.getTimestamp("arrival_datetime");
                String schedOriginId = String.valueOf(rs.getInt("origin_station_id"));
                String schedDestId = String.valueOf(rs.getInt("dest_station_id"));
                rs.close();
                stmt.close();

                Object[] leg = resolveLeg(conn, Integer.parseInt(schIdParam), originIdParam, destIdParam,
                                           schedDeparture, schedArrival, schedOriginId, schedDestId);

                if (leg == null) {
                    bookError = "That route isn't available on this train.";
                } else {
                    Timestamp boardTime = (Timestamp) leg[0];
                    double fareFraction = ((Double) leg[2]).doubleValue();

                    if (!boardTime.after(new java.util.Date())) {
                        bookError = "That train is no longer available.";
                    } else {
                        double finalFare = baseFare * fareFraction * (1 - (discountPercent / 100.0));

                        String insertSql = "INSERT INTO Reservation "
                                          + "(username, schedule_id, origin_station_id, dest_station_id, ticket_type, total_fare) "
                                          + "VALUES (?, ?, ?, ?, ?, ?)";
                        insertStmt = conn.prepareStatement(insertSql, Statement.RETURN_GENERATED_KEYS);
                        insertStmt.setString(1, username);
                        insertStmt.setInt(2, Integer.parseInt(schIdParam));
                        insertStmt.setInt(3, Integer.parseInt(originIdParam));
                        insertStmt.setInt(4, Integer.parseInt(destIdParam));
                        insertStmt.setString(5, bookTicketType);
                        insertStmt.setDouble(6, finalFare);
                        insertStmt.executeUpdate();

                        int newResNum = -1;
                        keys = insertStmt.getGeneratedKeys();
                        if (keys.next()) {
                            newResNum = keys.getInt(1);
                        }

                        response.sendRedirect(request.getContextPath() + "/home.jsp?tab=bookings&booked=1&res=" + newResNum);
                        return;
                    }
                }
            } else {
                bookError = "That train is no longer available.";
            }

        } catch (Exception e) {
            bookError = "Booking failed: " + e.getMessage();
        } finally {
            if (keys != null)       try { keys.close(); }       catch (Exception e) {}
            if (rs != null)         try { rs.close(); }         catch (Exception e) {}
            if (stmt != null)       try { stmt.close(); }       catch (Exception e) {}
            if (insertStmt != null) try { insertStmt.close(); } catch (Exception e) {}
            if (conn != null)       try { conn.close(); }       catch (Exception e) {}
        }
    }

    if ("POST".equalsIgnoreCase(request.getMethod()) && "bookRoundTrip".equals(request.getParameter("action"))) {
        String outIdParam = request.getParameter("outboundScheduleId");
        String retIdParam = request.getParameter("returnScheduleId");
        String rtTicketType = request.getParameter("ticketType");
        String rtFromStationId = request.getParameter("fromStationId");
        String rtToStationId = request.getParameter("toStationId");

        Connection conn = null;
        PreparedStatement legStmt = null;
        PreparedStatement insertStmt = null;
        PreparedStatement linkStmt = null;
        ResultSet rs = null;
        ResultSet keys = null;

        try {
            if (outIdParam == null || retIdParam == null || rtTicketType == null
                    || rtFromStationId == null || rtFromStationId.length() == 0
                    || rtToStationId == null || rtToStationId.length() == 0
                    || !(rtTicketType.equals("adult") || rtTicketType.equals("child")
                         || rtTicketType.equals("senior") || rtTicketType.equals("disabled"))) {
                throw new Exception("Missing or invalid booking details.");
            }

            String url = "jdbc:mysql://db:3306/train_reservation";
            Class.forName("com.mysql.jdbc.Driver").newInstance();
            conn = DriverManager.getConnection(url, "root", "rootpassword");

            String legSql = "SELECT tl.base_fare, td.discount_percent, s.origin_station_id, s.dest_station_id, "
                           + "s.departure_datetime, s.arrival_datetime "
                           + "FROM Schedule s "
                           + "JOIN TransitLine tl ON s.transit_line_id = tl.transit_line_id "
                           + "JOIN TicketDiscount td ON td.ticket_type = ? "
                           + "WHERE s.schedule_id = ? AND s.arrival_datetime >= NOW()";

            legStmt = conn.prepareStatement(legSql);
            legStmt.setString(1, rtTicketType);
            legStmt.setInt(2, Integer.parseInt(outIdParam));
            rs = legStmt.executeQuery();
            if (!rs.next()) {
                bookError = "Your outbound train is no longer available.";
            } else {
                double outBaseFare = rs.getDouble("base_fare");
                double outDiscount = rs.getDouble("discount_percent");
                Timestamp outSchedDeparture = rs.getTimestamp("departure_datetime");
                Timestamp outSchedArrival = rs.getTimestamp("arrival_datetime");
                String outSchedOriginId = String.valueOf(rs.getInt("origin_station_id"));
                String outSchedDestId = String.valueOf(rs.getInt("dest_station_id"));
                rs.close();
                legStmt.close();

                legStmt = conn.prepareStatement(legSql);
                legStmt.setString(1, rtTicketType);
                legStmt.setInt(2, Integer.parseInt(retIdParam));
                rs = legStmt.executeQuery();

                if (!rs.next()) {
                    bookError = "Your return train is no longer available.";
                } else {
                    double retBaseFare = rs.getDouble("base_fare");
                    double retDiscount = rs.getDouble("discount_percent");
                    Timestamp retSchedDeparture = rs.getTimestamp("departure_datetime");
                    Timestamp retSchedArrival = rs.getTimestamp("arrival_datetime");
                    String retSchedOriginId = String.valueOf(rs.getInt("origin_station_id"));
                    String retSchedDestId = String.valueOf(rs.getInt("dest_station_id"));
                    rs.close();
                    legStmt.close();

                    Object[] outLeg = resolveLeg(conn, Integer.parseInt(outIdParam), rtFromStationId, rtToStationId,
                                                  outSchedDeparture, outSchedArrival, outSchedOriginId, outSchedDestId);
                    Object[] retLeg = resolveLeg(conn, Integer.parseInt(retIdParam), rtToStationId, rtFromStationId,
                                                  retSchedDeparture, retSchedArrival, retSchedOriginId, retSchedDestId);

                    if (outLeg == null || retLeg == null) {
                        bookError = "That route isn't available on one of the selected trains.";
                    } else {
                        Timestamp outBoardTime = (Timestamp) outLeg[0];
                        Timestamp retBoardTime = (Timestamp) retLeg[0];
                        double outFareFraction = ((Double) outLeg[2]).doubleValue();
                        double retFareFraction = ((Double) retLeg[2]).doubleValue();

                        if (!retBoardTime.after(outBoardTime)) {
                            bookError = "Your return train must depart after your outbound train.";
                        } else {
                            double outFare = outBaseFare * outFareFraction * (1 - (outDiscount / 100.0));
                            double retFare = retBaseFare * retFareFraction * (1 - (retDiscount / 100.0));

                            String insertSql = "INSERT INTO Reservation "
                                              + "(username, schedule_id, origin_station_id, dest_station_id, ticket_type, total_fare) "
                                              + "VALUES (?, ?, ?, ?, ?, ?)";

                            insertStmt = conn.prepareStatement(insertSql, Statement.RETURN_GENERATED_KEYS);
                            insertStmt.setString(1, username);
                            insertStmt.setInt(2, Integer.parseInt(outIdParam));
                            insertStmt.setInt(3, Integer.parseInt(rtFromStationId));
                            insertStmt.setInt(4, Integer.parseInt(rtToStationId));
                            insertStmt.setString(5, rtTicketType);
                            insertStmt.setDouble(6, outFare);
                            insertStmt.executeUpdate();
                            keys = insertStmt.getGeneratedKeys();
                            int outResNum = -1;
                            if (keys.next()) { outResNum = keys.getInt(1); }
                            keys.close();
                            insertStmt.close();

                            insertStmt = conn.prepareStatement(insertSql, Statement.RETURN_GENERATED_KEYS);
                            insertStmt.setString(1, username);
                            insertStmt.setInt(2, Integer.parseInt(retIdParam));
                            insertStmt.setInt(3, Integer.parseInt(rtToStationId));
                            insertStmt.setInt(4, Integer.parseInt(rtFromStationId));
                            insertStmt.setString(5, rtTicketType);
                            insertStmt.setDouble(6, retFare);
                            insertStmt.executeUpdate();
                            keys = insertStmt.getGeneratedKeys();
                            int retResNum = -1;
                            if (keys.next()) { retResNum = keys.getInt(1); }
                            keys.close();
                            insertStmt.close();

                            String linkSql = "UPDATE Reservation SET linked_reservation_num = ? WHERE reservation_num = ?";
                            linkStmt = conn.prepareStatement(linkSql);
                            linkStmt.setInt(1, retResNum);
                            linkStmt.setInt(2, outResNum);
                            linkStmt.executeUpdate();
                            linkStmt.close();

                            linkStmt = conn.prepareStatement(linkSql);
                            linkStmt.setInt(1, outResNum);
                            linkStmt.setInt(2, retResNum);
                            linkStmt.executeUpdate();

                            response.sendRedirect(request.getContextPath() + "/home.jsp?tab=bookings&booked=1&res=" + outResNum + "&res2=" + retResNum);
                            return;
                        }
                    }
                }
            }
        } catch (Exception e) {
            bookError = "Booking failed: " + e.getMessage();
        } finally {
            if (keys != null)       try { keys.close(); }       catch (Exception e) {}
            if (rs != null)         try { rs.close(); }         catch (Exception e) {}
            if (legStmt != null)    try { legStmt.close(); }    catch (Exception e) {}
            if (insertStmt != null) try { insertStmt.close(); } catch (Exception e) {}
            if (linkStmt != null)   try { linkStmt.close(); }   catch (Exception e) {}
            if (conn != null)       try { conn.close(); }       catch (Exception e) {}
        }
    }
    if ("POST".equalsIgnoreCase(request.getMethod()) && "cancel".equals(request.getParameter("action"))) {
        String resNumParam = request.getParameter("reservationNum");

        Connection conn = null;
        PreparedStatement stmt = null;

        try {
            String url = "jdbc:mysql://db:3306/train_reservation";
            Class.forName("com.mysql.jdbc.Driver").newInstance();
            conn = DriverManager.getConnection(url, "root", "rootpassword");

            String sql = "UPDATE Reservation r JOIN Schedule s ON r.schedule_id = s.schedule_id "
                       + "SET r.status = 'cancelled' "
                       + "WHERE r.reservation_num = ? AND r.username = ? AND r.status = 'active' AND s.departure_datetime > NOW()";
            stmt = conn.prepareStatement(sql);
            stmt.setInt(1, Integer.parseInt(resNumParam));
            stmt.setString(2, username);

            int rows = stmt.executeUpdate();

            if (rows > 0) {
                response.sendRedirect(request.getContextPath() + "/home.jsp?tab=bookings&cancelled=1");
                return;
            } else {
                cancelError = "That reservation could not be cancelled.";
            }

        } catch (Exception e) {
            cancelError = "Cancellation failed: " + e.getMessage();
        } finally {
            if (stmt != null) try { stmt.close(); } catch (Exception e) {}
            if (conn != null) try { conn.close(); } catch (Exception e) {}
        }
    }

    if ("POST".equalsIgnoreCase(request.getMethod()) && "askQuestion".equals(request.getParameter("action"))) {
        String subject = request.getParameter("subject");
        String message = request.getParameter("message");

        Connection conn = null;
        PreparedStatement stmt = null;

        try {
            if (message == null || message.trim().length() == 0) {
                throw new Exception("Please enter a message.");
            }

            String url = "jdbc:mysql://db:3306/train_reservation";
            Class.forName("com.mysql.jdbc.Driver").newInstance();
            conn = DriverManager.getConnection(url, "root", "rootpassword");

            String questionText = (subject != null && subject.trim().length() > 0)
                    ? "[" + subject.trim() + "] " + message.trim()
                    : message.trim();

            String sql = "INSERT INTO Question (customer_username, question_text) VALUES (?, ?)";
            stmt = conn.prepareStatement(sql);
            stmt.setString(1, username);
            stmt.setString(2, questionText);
            stmt.executeUpdate();

            response.sendRedirect(request.getContextPath() + "/home.jsp?tab=support&asked=1");
            return;

        } catch (Exception e) {
            questionError = "Could not send your message: " + e.getMessage();
        } finally {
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
<title>Reserva - Home</title>
<link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&amp;display=swap" rel="stylesheet">
<link href="https://fonts.googleapis.com/css2?family=Material+Symbols+Outlined:wght,FILL@100..700,0..1&amp;display=swap" rel="stylesheet">
<style>

:root {
  --on-tertiary-fixed: #191c1e;
  --inverse-on-surface: #ecf1ff;
  --surface-container-highest: #d8e3fb;
  --secondary: #505f76;
  --primary-fixed-dim: #bec6e0;
  --surface-container-lowest: #ffffff;
  --tertiary: #000000;
  --on-secondary-container: #54647a;
  --on-primary-container: #7c839b;
  --background: #f9f9ff;
  --primary-fixed: #dae2fd;
  --outline-variant: #c6c6cd;
  --outline: #76777d;
  --primary: #000000;
  --on-background: #111c2d;
  --on-surface-variant: #45464d;
  --surface-variant: #d8e3fb;
  --surface-tint: #565e74;
  --surface-container-high: #dee8ff;
  --on-primary-fixed-variant: #3f465c;
  --surface-dim: #cfdaf2;
  --surface-bright: #f9f9ff;
  --on-secondary-fixed-variant: #38485d;
  --inverse-surface: #263143;
  --tertiary-container: #191c1e;
  --surface: #f9f9ff;
  --primary-container: #131b2e;
  --on-surface: #111c2d;
  --secondary-fixed-dim: #b7c8e1;
  --on-primary: #ffffff;
  --inverse-primary: #bec6e0;
  --secondary-container: #d0e1fb;
  --on-primary-fixed: #131b2e;
  --surface-container-low: #f0f3ff;
  --surface-container: #e7eeff;
  --secondary-fixed: #d3e4fe;
  --on-error: #ffffff;
  --error: #ba1a1a;
  --on-secondary: #ffffff;
  --on-tertiary-container: #818486;
  --on-tertiary: #ffffff;
  --tertiary-fixed: #e0e3e5;
  --on-tertiary-fixed-variant: #444749;
  --on-error-container: #93000a;
  --error-container: #ffdad6;
  --tertiary-fixed-dim: #c4c7c9;
  --on-secondary-fixed: #0b1c30;

  
  --success-bg: #dcfce7;
  --success-text: #15803d;
  --info-bg: #dbeafe;
  --info-text: #1d4ed8;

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

body {
  font-family: 'Inter', sans-serif;
  background-color: var(--background);
  color: var(--on-surface);
  min-height: 100vh;
  margin: 0;
  display: flex;
  flex-direction: column;
  -webkit-font-smoothing: antialiased;
}

h1, h2, h3, p, form { margin: 0; }
button { font: inherit; border: none; background: none; cursor: pointer; color: inherit; }
input, select, textarea { font-family: inherit; color: inherit; }
a { text-decoration: none; color: inherit; }

.material-symbols-outlined {
  font-variation-settings: 'FILL' 0, 'wght' 400, 'GRAD' 0, 'opsz' 24;
  vertical-align: middle;
}

.custom-shadow { box-shadow: 0px 4px 12px rgba(15, 23, 42, 0.08); }

main { flex-grow: 1; }


.top-nav {
  background-color: var(--surface);
  border-bottom: 1px solid var(--outline-variant);
  box-shadow: 0 1px 2px rgba(0, 0, 0, 0.05);
  width: 100%;
  position: sticky;
  top: 0;
  z-index: 50;
}
.nav-inner {
  display: flex;
  justify-content: space-between;
  align-items: center;
  height: 64px;
  padding: 0 var(--gutter);
  max-width: var(--max-width);
  margin: 0 auto;
}
.brand { display: flex; align-items: center; gap: var(--space-sm); cursor: pointer; }
.brand .material-symbols-outlined { color: var(--primary); font-size: 32px; }
.brand .brand-name { font-size: 24px; line-height: 32px; font-weight: 700; color: var(--primary); }

.main-nav { display: none; align-items: center; gap: var(--space-xl); }
@media (min-width: 768px) { .main-nav { display: flex; } }
.main-nav a {
  font-size: 14px;
  line-height: 20px;
  letter-spacing: 0.01em;
  font-weight: 500;
  color: var(--secondary);
  transition: color 0.15s, opacity 0.1s;
  padding-bottom: 4px;
}
.main-nav a.active { color: var(--primary); border-bottom: 2px solid var(--primary); }
.main-nav a:hover { color: var(--primary); }
.main-nav a:active { opacity: 0.8; }

.nav-actions { display: flex; align-items: center; gap: var(--space-md); }
.profile-btn {
  display: flex;
  align-items: center;
  gap: var(--space-sm);
  font-size: 14px;
  font-weight: 500;
  color: var(--on-surface-variant);
  padding: 4px var(--space-sm);
  border-radius: var(--radius-lg);
  cursor: pointer;
  transition: background-color 0.15s;
}
.profile-btn:hover { background-color: var(--surface-container-low); }
.logout-btn {
  color: var(--on-surface-variant);
  display: inline-flex;
  align-items: center;
  cursor: pointer;
  transition: color 0.15s;
}
.logout-btn:hover { color: var(--primary); }

.flash-banner {
  max-width: var(--max-width);
  margin: var(--space-md) auto 0;
  padding: var(--space-sm) var(--gutter);
  background-color: var(--success-bg);
  color: var(--success-text);
  border-radius: var(--radius-lg);
  display: flex;
  align-items: center;
  gap: var(--space-sm);
  font-size: 14px;
  font-weight: 500;
}
.flash-banner .material-symbols-outlined { font-size: 20px; }

.form-error {
  background-color: var(--error-container);
  color: var(--error);
  padding: 12px 16px;
  border-radius: var(--radius-lg);
  font-size: 14px;
}


.page { display: none; }
.page.active { display: block; }

.page-content {
  max-width: var(--max-width);
  margin: 0 auto;
  padding-left: var(--space-md);
  padding-right: var(--space-md);
}
@media (min-width: 768px) {
  .page-content { padding-left: var(--gutter); padding-right: var(--gutter); }
}
#page-bookings .page-content { padding-top: var(--space-2xl); padding-bottom: var(--space-2xl); }
#page-support .page-content { padding-top: var(--space-xl); padding-bottom: var(--space-xl); }

.page-header { margin-bottom: var(--space-xl); }
.page-header-title {
  font-size: 48px;
  line-height: 56px;
  letter-spacing: -0.02em;
  font-weight: 700;
  color: var(--primary);
  margin-bottom: var(--space-sm);
}
.page-header-subtitle { font-size: 18px; line-height: 28px; color: var(--secondary); }
.page-header.centered { text-align: center; }
@media (min-width: 768px) { .page-header.centered { text-align: left; } }
.page-header-subtitle.intro { max-width: 672px; }


.card {
  background-color: var(--surface-container-lowest);
  border: 1px solid var(--outline-variant);
  border-radius: var(--radius-xl);
  padding: var(--space-lg);
  box-shadow: 0 1px 2px rgba(15, 23, 42, 0.05);
}
.card-header { display: flex; align-items: center; gap: var(--space-sm); margin-bottom: var(--space-lg); }
.card-header .material-symbols-outlined { color: var(--primary); }
.card-title { font-size: 24px; line-height: 32px; font-weight: 600; }


.btn-text {
  font-size: 14px;
  line-height: 20px;
  letter-spacing: 0.01em;
  font-weight: 500;
  color: var(--secondary);
  text-decoration: underline;
  text-underline-offset: 4px;
  cursor: pointer;
  transition: color 0.15s;
}
.btn-text:hover { color: var(--primary); }

.btn-primary {
  font-size: 14px;
  line-height: 20px;
  letter-spacing: 0.01em;
  font-weight: 500;
  color: var(--on-primary);
  background-color: var(--primary);
  padding: var(--space-sm) var(--space-lg);
  border-radius: var(--radius);
  white-space: nowrap;
  cursor: pointer;
  transition: background-color 0.15s;
}
.btn-primary:hover { background-color: var(--on-surface-variant); }

.btn-outline {
  font-size: 14px;
  line-height: 20px;
  letter-spacing: 0.01em;
  font-weight: 500;
  color: var(--primary);
  border: 1px solid var(--outline);
  border-radius: var(--radius);
  padding: var(--space-md) var(--space-2xl);
  cursor: pointer;
  transition: background-color 0.15s;
}
.btn-outline:hover { background-color: var(--surface-container); }


.hero { position: relative; width: 100%; height: 540px; display: flex; align-items: center; justify-content: center; }
.hero-bg { position: absolute; inset: 0; z-index: 0; }
.hero-gradient {
  position: absolute;
  inset: 0;
  background: linear-gradient(180deg, rgba(19, 27, 46, 0.7) 0%, rgba(19, 27, 46, 0.3) 100%);
}
.hero-content {
  position: relative;
  z-index: 10;
  width: 100%;
  max-width: var(--max-width);
  padding: 0 var(--gutter);
  margin: 0 auto;
  color: #ffffff;
}
.hero-text { max-width: 720px; }
.hero-text h1 { font-size: 48px; line-height: 56px; letter-spacing: -0.02em; font-weight: 700; margin: 0 0 var(--space-md) 0; }
.hero-text p { font-size: 18px; line-height: 28px; margin: 0 0 var(--space-xl) 0; opacity: 0.9; }

.search-card { background-color: #ffffff; padding: var(--space-lg); border-radius: var(--radius-xl); color: var(--on-surface); }
.search-grid { display: grid; grid-template-columns: 1fr; gap: var(--space-md); align-items: end; }
@media (min-width: 768px) { .search-grid { grid-template-columns: repeat(4, 1fr); } }

.field { display: flex; flex-direction: column; gap: var(--space-xs); }
.field label {
  font-size: 12px;
  line-height: 16px;
  letter-spacing: 0.05em;
  font-weight: 600;
  color: var(--secondary);
  text-transform: uppercase;
}
.input-wrap { position: relative; }
.input-wrap input,
.input-wrap select {
  width: 100%;
  padding: 12px var(--space-md);
  border: 1px solid var(--outline-variant);
  border-radius: var(--radius-lg);
  font-family: 'Inter', sans-serif;
  font-size: 16px;
  line-height: 24px;
  outline: none;
  transition: all 0.15s;
  background-color: var(--surface-container-lowest);
  color: var(--on-surface);
}
.input-wrap input:focus,
.input-wrap select:focus { box-shadow: 0 0 0 2px var(--primary-container); border-color: var(--primary); }

.assistance-field { display: flex; align-items: center; height: 50px; padding-left: var(--space-md); }
.assistance-label { display: flex; align-items: flex-start; cursor: pointer; gap: var(--space-sm); }
.assistance-label input[type="checkbox"] {
  width: 20px;
  height: 20px;
  margin-top: 4px;
  border: 1px solid var(--outline-variant);
  border-radius: var(--radius);
  cursor: pointer;
}
.assistance-text { display: flex; flex-direction: column; }
.assistance-text .main {
  font-size: 12px;
  line-height: 16px;
  letter-spacing: 0.05em;
  font-weight: 600;
  color: var(--secondary);
  text-transform: uppercase;
  transition: color 0.15s;
}
.assistance-label:hover .main { color: var(--primary); }
.assistance-text .sub {
  font-size: 10px;
  color: var(--outline);
  text-transform: uppercase;
  letter-spacing: -0.02em;
  line-height: 1;
  margin-top: 4px;
}

.search-actions { margin-top: var(--space-lg); display: flex; justify-content: flex-end; }
.search-btn {
  background-color: var(--primary-container);
  color: var(--on-primary);
  font-size: 14px;
  font-weight: 500;
  letter-spacing: 0.01em;
  padding: var(--space-md) var(--space-2xl);
  border-radius: var(--radius-lg);
  cursor: pointer;
  display: flex;
  align-items: center;
  gap: var(--space-md);
  transition: opacity 0.15s, transform 0.1s;
}
.search-btn:hover { opacity: 0.9; }
.search-btn:active { transform: scale(0.98); }

.results-section { max-width: var(--max-width); margin: 0 auto; padding: var(--space-2xl) var(--gutter); }
.results-section h2 { font-size: 24px; line-height: 32px; font-weight: 600; margin: 0 0 var(--space-md) 0; color: var(--on-surface); }
.empty-state { display: flex; flex-direction: column; align-items: center; justify-content: center; padding: var(--space-2xl) 0; text-align: center; gap: var(--space-md); }
.empty-state .material-symbols-outlined { color: var(--outline); font-size: 64px; }
.empty-state h3 { font-size: 24px; line-height: 32px; font-weight: 600; margin: 0; color: var(--on-surface); }
.empty-state p { font-size: 16px; line-height: 24px; margin: var(--space-xs) 0 0 0; color: var(--secondary); }


.tabs { display: flex; border-bottom: 1px solid var(--outline-variant); margin-bottom: var(--space-xl); }
.tab {
  padding: var(--space-md) var(--space-lg);
  font-size: 14px;
  line-height: 20px;
  letter-spacing: 0.01em;
  font-weight: 500;
  color: var(--on-surface-variant);
  position: relative;
  cursor: pointer;
  transition: color 0.15s;
}
.tab:hover { color: var(--primary); }
.tab:active { opacity: 0.7; }
.tab.tab-active { color: var(--primary); }
.tab.tab-active::after {
  content: '';
  position: absolute;
  bottom: -2px;
  left: 0;
  right: 0;
  height: 2px;
  background-color: #000000;
}

.bookings-list { display: flex; flex-direction: column; gap: var(--space-sm); }
.tab-item.tab-hidden { display: none !important; }
.result-meta {
  font-size: 12px;
  line-height: 16px;
  letter-spacing: 0.05em;
  font-weight: 600;
  text-transform: uppercase;
  color: var(--secondary);
  margin-bottom: var(--space-sm);
}
.booking-card-meta {
  font-size: 12px;
  color: var(--on-surface-variant);
}

.booking-card {
  background-color: var(--surface-container-lowest);
  border: 1px solid var(--outline-variant);
  border-radius: var(--radius-xl);
  padding: var(--space-lg);
  display: flex;
  flex-direction: column;
  justify-content: space-between;
  transition: box-shadow 0.2s cubic-bezier(0.4, 0, 0.2, 1), transform 0.2s cubic-bezier(0.4, 0, 0.2, 1);
}
@media (min-width: 768px) { .booking-card { flex-direction: row; align-items: center; } }
.booking-card:hover { box-shadow: 0 4px 12px rgba(15, 23, 42, 0.08); }

.booking-card-fields { display: grid; grid-template-columns: 1fr; gap: var(--space-xl); flex-grow: 1; }
@media (min-width: 768px) { .booking-card-fields { grid-template-columns: repeat(3, 1fr); } }
.booking-card-field { display: flex; flex-direction: column; }
.booking-card-label {
  font-size: 12px;
  line-height: 16px;
  letter-spacing: 0.05em;
  font-weight: 600;
  color: var(--on-surface-variant);
  text-transform: uppercase;
  margin-bottom: var(--space-xs);
}
.booking-card-value { font-size: 24px; line-height: 32px; font-weight: 600; color: var(--on-surface); }
.booking-card-value-date { font-size: 18px; line-height: 28px; font-weight: 400; }

.booking-card-actions { margin-top: var(--space-lg); display: flex; align-items: center; gap: var(--space-lg); }
@media (min-width: 768px) { .booking-card-actions { margin-top: 0; } }

.table-wrap { overflow-x: auto; border: 1px solid var(--outline-variant); border-radius: var(--radius); }
.data-table { width: 100%; border-collapse: collapse; font-size: 14px; }
.data-table th, .data-table td { padding: var(--space-sm) var(--space-md); text-align: left; white-space: nowrap; }
.data-table thead th {
  font-size: 12px; letter-spacing: 0.03em; text-transform: uppercase; font-weight: 600;
  color: var(--on-surface-variant); background-color: var(--surface-container); border-bottom: 1px solid var(--outline-variant);
}
.data-table tbody tr:not(:last-child) td { border-bottom: 1px solid var(--outline-variant); }
.data-table tbody td { color: var(--on-surface); }
.text-right { text-align: right; }

.new-journey { margin-top: var(--space-2xl); display: flex; justify-content: center; }


.support-layout { display: grid; grid-template-columns: 1fr; gap: var(--space-lg); align-items: start; }
@media (min-width: 1024px) { .support-layout { grid-template-columns: repeat(12, 1fr); } }
.support-main { display: flex; flex-direction: column; gap: var(--space-xl); }
@media (min-width: 1024px) { .support-main { grid-column: span 8; } }
.support-aside { display: flex; flex-direction: column; gap: var(--space-lg); }
@media (min-width: 1024px) { .support-aside { grid-column: span 4; } }

.search-box { position: relative; margin-bottom: var(--space-lg); }
.search-box-input {
  width: 100%;
  background-color: var(--surface-container-low);
  border: 1px solid var(--outline-variant);
  border-radius: var(--radius-lg);
  padding: var(--space-sm) var(--space-md);
  font-family: inherit;
  font-size: 16px;
  transition: box-shadow 0.15s, border-color 0.15s;
}
.search-box-input:focus { outline: none; border-color: var(--primary); box-shadow: 0 0 0 2px var(--primary); }

.faq-list { display: flex; flex-direction: column; gap: var(--space-md); }
.faq-item { border-bottom: 1px solid var(--surface-container); padding-bottom: var(--space-md); }
.faq-item-question {
  display: flex;
  justify-content: space-between;
  align-items: center;
  width: 100%;
  text-align: left;
  font-size: 14px;
  line-height: 20px;
  letter-spacing: 0.01em;
  font-weight: 500;
  padding: var(--space-sm) 0;
  transition: color 0.15s;
}
.faq-item-question:hover { color: var(--primary); }
.faq-item-icon.open { color: var(--primary); }
.faq-item-answer {
  display: none;
  font-size: 16px;
  line-height: 24px;
  color: var(--on-surface-variant);
  margin-top: var(--space-sm);
  padding-right: var(--space-lg);
}
.faq-item-answer.open { display: block; }

.contact-form { display: grid; grid-template-columns: 1fr; gap: var(--space-lg); }
@media (min-width: 768px) { .contact-form { grid-template-columns: 1fr 1fr; } }
.form-group { grid-column: 1 / -1; display: flex; flex-direction: column; gap: var(--space-xs); }
.form-label {
  font-size: 12px;
  line-height: 16px;
  letter-spacing: 0.05em;
  font-weight: 600;
  color: var(--secondary);
}
.form-control {
  width: 100%;
  background-color: var(--surface-container-low);
  border: 1px solid var(--outline-variant);
  border-radius: var(--radius-lg);
  padding: var(--space-sm) var(--space-md);
  font-family: inherit;
  font-size: 16px;
  transition: box-shadow 0.15s, border-color 0.15s;
}
.form-control:focus { outline: none; border-color: var(--primary); box-shadow: 0 0 0 2px var(--primary); }
textarea.form-control { resize: none; }
.form-actions { grid-column: 1 / -1; display: flex; justify-content: flex-end; }
.btn-send {
  display: inline-flex;
  align-items: center;
  gap: var(--space-sm);
  background-color: var(--primary);
  color: var(--on-primary);
  font-size: 14px;
  line-height: 20px;
  letter-spacing: 0.01em;
  font-weight: 500;
  padding: var(--space-md) var(--space-2xl);
  border-radius: var(--radius-lg);
  cursor: pointer;
  transition: opacity 0.15s, transform 0.1s;
}
.btn-send:hover { opacity: 0.9; }
.btn-send:active { transform: scale(0.98); }
.btn-send .material-symbols-outlined { font-size: 18px; }

.support-cases-card { position: sticky; top: 96px; }
.support-cases { display: flex; flex-direction: column; gap: var(--space-md); margin-bottom: var(--space-lg); }
.support-case {
  padding: var(--space-md);
  background-color: var(--surface);
  border: 1px solid var(--outline-variant);
  border-radius: var(--radius-lg);
  cursor: pointer;
  transition: border-color 0.15s;
}
.support-case:hover { border-color: var(--primary); }
.support-case.muted { opacity: 0.6; }
.support-case-header { display: flex; justify-content: space-between; align-items: flex-start; margin-bottom: var(--space-xs); }
.support-case-title {
  font-size: 14px;
  line-height: 20px;
  letter-spacing: 0.01em;
  font-weight: 500;
  color: var(--on-surface);
  transition: color 0.15s;
}
.support-case:hover .support-case-title { color: var(--primary); }
.support-case-description {
  font-size: 16px;
  line-height: 24px;
  color: var(--on-surface-variant);
  margin-bottom: var(--space-sm);
  overflow: hidden;
  display: -webkit-box;
  -webkit-line-clamp: 1;
  -webkit-box-orient: vertical;
}
.support-case-meta { display: flex; align-items: center; gap: 4px; color: var(--secondary); }
.support-case-meta .material-symbols-outlined { font-size: 16px; }
.support-case-date { font-size: 11px; line-height: 16px; letter-spacing: 0.05em; font-weight: 600; }

.support-case-answer {
  margin-bottom: var(--space-sm);
  padding: var(--space-sm) var(--space-md);
  background-color: var(--surface-container-low);
  border-left: 3px solid var(--primary);
  border-radius: var(--radius-lg);
}
.support-case-answer-label {
  display: block;
  font-size: 11px;
  line-height: 16px;
  letter-spacing: 0.05em;
  font-weight: 600;
  text-transform: uppercase;
  color: var(--secondary);
  margin-bottom: 4px;
}
.support-case-answer-text {
  font-size: 14px;
  line-height: 20px;
  color: var(--on-surface);
  overflow: hidden;
  display: -webkit-box;
  -webkit-line-clamp: 3;
  -webkit-box-orient: vertical;
}

.badge {
  font-size: 10px;
  line-height: 16px;
  letter-spacing: 0.05em;
  font-weight: 600;
  text-transform: uppercase;
  padding: 4px 8px;
  border-radius: var(--radius-full);
  white-space: nowrap;
}
.badge-resolved { background-color: var(--success-bg); color: var(--success-text); }
.badge-open { background-color: var(--info-bg); color: var(--info-text); }
.badge-closed { background-color: var(--surface-variant); color: var(--on-surface-variant); }

.view-all-link {
  display: block;
  width: 100%;
  text-align: center;
  font-size: 12px;
  line-height: 16px;
  letter-spacing: 0.05em;
  font-weight: 600;
  color: var(--primary);
  transition: text-decoration 0.15s;
}
.view-all-link:hover { text-decoration: underline; }
</style>
</head>
<body>

<header class="top-nav">
  <div class="nav-inner">
    <div class="brand">
      <span class="material-symbols-outlined">train</span>
      <span class="brand-name">Reserva</span>
    </div>
    <nav class="main-nav">
      <a class="<%= "explore".equals(initialTab) ? "active" : "" %>" data-page="explore" href="#explore">Explore</a>
      <a class="<%= "bookings".equals(initialTab) ? "active" : "" %>" data-page="bookings" href="#bookings">My Bookings</a>
      <a class="<%= "support".equals(initialTab) ? "active" : "" %>" data-page="support" href="#support">Support</a>
    </nav>
    <div class="nav-actions">
      <button class="profile-btn">
        <span class="material-symbols-outlined">account_circle</span>
        <span><%= usernameSafe %></span>
      </button>
      <a class="logout-btn" href="<%= request.getContextPath() %>/logout.jsp">
        <span class="material-symbols-outlined">logout</span>
      </a>
    </div>
  </div>
</header>

<% if (flashMessage != null) { %>
<div class="flash-banner">
  <span class="material-symbols-outlined">check_circle</span>
  <span><%= flashMessage.replace("&","&amp;").replace("<","&lt;").replace(">","&gt;") %></span>
</div>
<% } %>

<main>

  
  <section id="page-explore" class="page<%= "explore".equals(initialTab) ? " active" : "" %>">
    <div class="hero">
      <div class="hero-bg">
        <div class="hero-gradient"></div>
      </div>
      <div class="hero-content">
        <div class="hero-text">
          <h1>Find your next journey<%= (firstname != null && firstname.trim().length() > 0) ? ", " + firstnameSafe : "" %>.</h1>
          <p>Seamless rail reservations for the professional traveler.</p>
        </div>

        <div class="search-card custom-shadow">
          <% if (bookError != null) { %>
          <div class="form-error" style="margin-bottom:var(--space-md);"><%= bookError.replace("&","&amp;").replace("<","&lt;").replace(">","&gt;") %></div>
          <% } %>
          <form method="get" action="<%= request.getContextPath() %>/home.jsp">
            <input type="hidden" name="tab" value="explore">
            <input type="hidden" name="fromStationId" id="fromStationIdValue" value="<%= fromStationIdSafe %>">
            <input type="hidden" name="toStationId" id="toStationIdValue" value="<%= toStationIdSafe %>">
            <datalist id="stationOptionsList">
              <% for (String[] station : stationOptions) { %>
                <option value="<%= escapeHtml(station[1] + ", " + station[2]) %>"></option>
              <% } %>
            </datalist>
            <div class="search-grid">
              <div class="field">
                <label for="fromStationId">From</label>
                <div class="input-wrap">
                  <input type="text" id="fromStationId" name="fromStationLabel" list="stationOptionsList" placeholder="Search stations..." value="<%= fromStationLabelSafe %>" autocomplete="off" required>
                </div>
              </div>

              <div class="field">
                <label for="toStationId">To</label>
                <div class="input-wrap">
                  <input type="text" id="toStationId" name="toStationLabel" list="stationOptionsList" placeholder="Search stations..." value="<%= toStationLabelSafe %>" autocomplete="off" required>
                </div>
              </div>

              <div class="field">
                <label for="travelDate">Date</label>
                <div class="input-wrap">
                  <input type="date" id="travelDate" name="travelDate" value="<%= travelDateSafe %>">
                </div>
              </div>

              <div class="field">
                <label for="tripType">Trip Type</label>
                <div class="input-wrap">
                  <select id="tripType" name="tripType">
                    <option value="oneway" <%= "oneway".equals(tripType) ? "selected" : "" %>>One Way</option>
                    <option value="roundtrip" <%= "roundtrip".equals(tripType) ? "selected" : "" %>>Round Trip</option>
                  </select>
                </div>
              </div>

              <div class="field roundtrip-only" id="returnDateGroup" style="<%= "roundtrip".equals(tripType) ? "" : "display:none;" %>">
                <label for="returnDate">Return Date</label>
                <div class="input-wrap">
                  <input type="date" id="returnDate" name="returnDate" value="<%= returnDateSafe %>">
                </div>
              </div>

              <div class="field">
                <label for="ticketType">Ticket Type</label>
                <div class="input-wrap">
                  <select id="ticketType" name="ticketType">
                    <option value="adult" <%= "adult".equals(ticketType) ? "selected" : "" %>>Adult</option>
                    <option value="child" <%= "child".equals(ticketType) ? "selected" : "" %>>Child · 25% off</option>
                    <option value="senior" <%= "senior".equals(ticketType) ? "selected" : "" %>>Senior · 35% off</option>
                    <option value="disabled" <%= "disabled".equals(ticketType) ? "selected" : "" %>>Disabled / Assistance · 50% off</option>
                  </select>
                </div>
              </div>

              <div class="field">
                <label for="sortBy">Sort By</label>
                <div class="input-wrap">
                  <select id="sortBy" name="sortBy">
                    <option value="departure" <%= "departure".equals(sortBy) ? "selected" : "" %>>Departure Time</option>
                    <option value="arrival" <%= "arrival".equals(sortBy) ? "selected" : "" %>>Arrival Time</option>
                    <option value="fare" <%= "fare".equals(sortBy) ? "selected" : "" %>>Fare: Low to High</option>
                  </select>
                </div>
              </div>
            </div>

            <div class="search-actions">
              <button type="submit" class="search-btn">
                <span>Search for a Reservation</span>
                <span class="material-symbols-outlined">arrow_forward</span>
              </button>
            </div>
          </form>
        </div>
      </div>
    </div>

    <%
        String viewStopsId = request.getParameter("viewStops");
        List<String[]> stopDetails = new ArrayList<String[]>();
        if (viewStopsId != null && viewStopsId.length() > 0) {
            Connection vsConn = null;
            PreparedStatement vsStmt = null;
            ResultSet vsRs = null;
            try {
                String url = "jdbc:mysql://db:3306/train_reservation";
                Class.forName("com.mysql.jdbc.Driver").newInstance();
                vsConn = DriverManager.getConnection(url, "root", "rootpassword");

                vsStmt = vsConn.prepareStatement(
                    "SELECT tl.base_fare, td.discount_percent FROM Schedule s " +
                    "JOIN TransitLine tl ON s.transit_line_id = tl.transit_line_id " +
                    "JOIN TicketDiscount td ON td.ticket_type = ? " +
                    "WHERE s.schedule_id = ?"
                );
                vsStmt.setString(1, ticketType);
                vsStmt.setString(2, viewStopsId);
                vsRs = vsStmt.executeQuery();
                double vsBaseFare = 0;
                double vsDiscount = 0;
                if (vsRs.next()) {
                    vsBaseFare = vsRs.getDouble("base_fare");
                    vsDiscount = vsRs.getDouble("discount_percent");
                }
                vsRs.close();
                vsStmt.close();

                vsStmt = vsConn.prepareStatement(
                    "SELECT sta.name, sta.city, st.stop_order, st.arrival_datetime, st.departure_datetime " +
                    "FROM Stop st JOIN Station sta ON st.station_id = sta.station_id " +
                    "WHERE st.schedule_id = ? ORDER BY st.stop_order"
                );
                vsStmt.setString(1, viewStopsId);
                vsRs = vsStmt.executeQuery();
                List<Object[]> rawStops = new ArrayList<Object[]>();
                while (vsRs.next()) {
                    rawStops.add(new Object[] {
                        vsRs.getString("name"), vsRs.getString("city"), vsRs.getInt("stop_order"),
                        vsRs.getTimestamp("arrival_datetime"), vsRs.getTimestamp("departure_datetime")
                    });
                }
                int segments = rawStops.size() - 1;
                double perSegmentFare = (segments > 0) ? (vsBaseFare / segments) : 0;
                SimpleDateFormat vsFmt = new SimpleDateFormat("h:mm a");
                for (int i = 0; i < rawStops.size(); i++) {
                    Object[] row = rawStops.get(i);
                    Timestamp arr = (Timestamp) row[3];
                    Timestamp dep = (Timestamp) row[4];
                    double fareToHere = perSegmentFare * i * (1 - (vsDiscount / 100.0));
                    stopDetails.add(new String[] {
                        String.valueOf(row[2]), (String) row[0], (String) row[1],
                        arr == null ? "\u2014" : vsFmt.format(arr),
                        dep == null ? "\u2014" : vsFmt.format(dep),
                        String.format(java.util.Locale.US, "%.2f", fareToHere)
                    });
                }
            } catch (Exception e) {
            } finally {
                if (vsRs != null)   try { vsRs.close(); }   catch (Exception e) {}
                if (vsStmt != null) try { vsStmt.close(); } catch (Exception e) {}
                if (vsConn != null) try { vsConn.close(); } catch (Exception e) {}
            }
        }
    %>

    <section class="results-section">
      <h2>Search Results</h2>
      <% if ("roundtrip".equals(tripType) && searchPerformed) { %>
        <p style="color:var(--secondary); margin-top:-8px; margin-bottom:16px;">
          <% if (isReturnLegSearch) { %>
            Step 2 of 2: choose your <strong>return</strong> train.
          <% } else { %>
            Step 1 of 2: choose your <strong>outbound</strong> train.
          <% } %>
        </p>
      <% } %>
      <%
          if (!searchPerformed) {
      %>
      <div class="empty-state">
        <span class="material-symbols-outlined">train</span>
        <div>
          <h3>No journeys searched yet</h3>
          <p>Enter your trip details above to find available trains.</p>
        </div>
      </div>
      <%
          } else {
              String searchError = null;
              int resultCount = 0;
              List<Object[]> legResults = new ArrayList<Object[]>();

              String searchFromStationId = isReturnLegSearch ? toStationId : fromStationId;
              String searchToStationId   = isReturnLegSearch ? fromStationId : toStationId;
              String searchDate          = isReturnLegSearch ? returnDate : travelDate;
              boolean hasDate = (searchDate != null && searchDate.trim().length() > 0);
              String searchFromTrimmed = (searchFromStationId == null) ? "" : searchFromStationId.trim();
              String searchToTrimmed   = (searchToStationId == null)   ? "" : searchToStationId.trim();

              String searchFromLabel = "";
              String searchToLabel = "";
              for (String[] station : stationOptions) {
                  if (station[0].equals(searchFromTrimmed)) { searchFromLabel = station[1] + ", " + station[2]; }
                  if (station[0].equals(searchToTrimmed))   { searchToLabel   = station[1] + ", " + station[2]; }
              }
              String searchFromLabelSafe = escapeHtml(searchFromLabel);
              String searchToLabelSafe   = escapeHtml(searchToLabel);

              Connection conn = null;
              PreparedStatement stmt = null;
              ResultSet rs = null;

              try {
                  String url = "jdbc:mysql://db:3306/train_reservation";
                  Class.forName("com.mysql.jdbc.Driver").newInstance();
                  conn = DriverManager.getConnection(url, "root", "rootpassword");

                  String candSql = "SELECT s.schedule_id, s.train_id, s.origin_station_id, s.dest_station_id, "
                                  + "s.departure_datetime, s.arrival_datetime, tl.line_name, tl.base_fare, td.discount_percent "
                                  + "FROM Schedule s "
                                  + "JOIN TransitLine tl ON s.transit_line_id = tl.transit_line_id "
                                  + "JOIN TicketDiscount td ON td.ticket_type = ? "
                                  + "WHERE (s.origin_station_id = ? OR EXISTS (SELECT 1 FROM Stop bst WHERE bst.schedule_id = s.schedule_id AND bst.station_id = ?)) "
                                  + "AND (s.dest_station_id = ? OR EXISTS (SELECT 1 FROM Stop ast WHERE ast.schedule_id = s.schedule_id AND ast.station_id = ?)) "
                                  + "AND s.arrival_datetime >= NOW()";

                  stmt = conn.prepareStatement(candSql);
                  stmt.setString(1, ticketType);
                  stmt.setString(2, searchFromTrimmed);
                  stmt.setString(3, searchFromTrimmed);
                  stmt.setString(4, searchToTrimmed);
                  stmt.setString(5, searchToTrimmed);
                  rs = stmt.executeQuery();

                  java.util.Date now = new java.util.Date();
                  while (rs.next()) {
                      int scheduleId = rs.getInt("schedule_id");
                      Timestamp schedDeparture = rs.getTimestamp("departure_datetime");
                      Timestamp schedArrival = rs.getTimestamp("arrival_datetime");
                      String schedOriginId = String.valueOf(rs.getInt("origin_station_id"));
                      String schedDestId = String.valueOf(rs.getInt("dest_station_id"));

                      Object[] leg = resolveLeg(conn, scheduleId, searchFromTrimmed, searchToTrimmed,
                                                 schedDeparture, schedArrival, schedOriginId, schedDestId);
                      if (leg == null) { continue; }

                      Timestamp boardTime  = (Timestamp) leg[0];
                      Timestamp alightTime = (Timestamp) leg[1];
                      double fareFraction  = ((Double) leg[2]).doubleValue();

                      if (!boardTime.after(now)) { continue; }
                      if (hasDate) {
                          SimpleDateFormat dateKeyFmt = new SimpleDateFormat("yyyy-MM-dd");
                          if (!dateKeyFmt.format(boardTime).equals(searchDate.trim())) { continue; }
                      }

                      double baseFare = rs.getDouble("base_fare");
                      double discountPercent = rs.getDouble("discount_percent");
                      double finalFare = baseFare * fareFraction * (1 - (discountPercent / 100.0));

                      legResults.add(new Object[] {
                          Integer.valueOf(scheduleId), Integer.valueOf(rs.getInt("train_id")), rs.getString("line_name"),
                          boardTime, alightTime, Double.valueOf(finalFare)
                      });
                  }

                  Comparator<Object[]> resultCmp;
                  if ("arrival".equals(sortBy)) {
                      resultCmp = new Comparator<Object[]>() {
                          public int compare(Object[] a, Object[] b) { return ((Timestamp) a[4]).compareTo((Timestamp) b[4]); }
                      };
                  } else if ("fare".equals(sortBy)) {
                      resultCmp = new Comparator<Object[]>() {
                          public int compare(Object[] a, Object[] b) { return ((Double) a[5]).compareTo((Double) b[5]); }
                      };
                  } else {
                      resultCmp = new Comparator<Object[]>() {
                          public int compare(Object[] a, Object[] b) { return ((Timestamp) a[3]).compareTo((Timestamp) b[3]); }
                      };
                  }
                  Collections.sort(legResults, resultCmp);
              } catch (Exception e) {
                  searchError = "We couldn't complete that search: " + e.getMessage();
              } finally {
                  if (rs != null)   try { rs.close(); }   catch (Exception e) {}
                  if (stmt != null) try { stmt.close(); } catch (Exception e) {}
                  if (conn != null) try { conn.close(); } catch (Exception e) {}
              }

              if (searchError != null) {
      %>
      <div class="empty-state">
        <span class="material-symbols-outlined">error</span>
        <div>
          <h3>Search failed</h3>
          <p><%= escapeHtml(searchError) %></p>
        </div>
      </div>
      <%
              } else {
                  try {
                      for (Object[] leg : legResults) {
                          resultCount++;

                          int scheduleId = ((Integer) leg[0]).intValue();
                          int trainId = ((Integer) leg[1]).intValue();
                          String lineName = (String) leg[2];
                          Timestamp boardTime = (Timestamp) leg[3];
                          Timestamp alightTime = (Timestamp) leg[4];
                          double finalFare = ((Double) leg[5]).doubleValue();

                          int hr = boardTime.getHours();
                          int mi = boardTime.getMinutes();
                          String ampm = (hr < 12) ? "AM" : "PM";
                          int hr12 = hr % 12;
                          if (hr12 == 0) { hr12 = 12; }
                          String miStr = (mi < 10 ? "0" : "") + mi;
                          String depLabel = monthNames[boardTime.getMonth()] + " " + boardTime.getDate() + ", " + (boardTime.getYear() + 1900) + " \u00b7 " + hr12 + ":" + miStr + " " + ampm;

                          long diffMin = (alightTime.getTime() - boardTime.getTime()) / 60000;
                          String durationLabel = (diffMin / 60) + "h " + (diffMin % 60) + "m";

                          String lineNameSafe = escapeHtml(lineName);
                  %>
      <div class="booking-card">
        <div class="result-meta">Train #<%= trainId %> &middot; <%= lineNameSafe %> &middot; <%= durationLabel %></div>
        <div class="booking-card-fields">
          <div class="booking-card-field">
            <span class="booking-card-label">Route</span>
            <span class="booking-card-value"><%= searchFromLabelSafe %> &rarr; <%= searchToLabelSafe %></span>
          </div>
          <div class="booking-card-field">
            <span class="booking-card-label">Departs</span>
            <span class="booking-card-value booking-card-value-date"><%= depLabel %></span>
          </div>
          <div class="booking-card-field">
            <span class="booking-card-label">Fare</span>
            <span class="booking-card-value">$<%= String.format(java.util.Locale.US, "%.2f", finalFare) %></span>
          </div>
        </div>
        <%
            boolean stopsShown = viewStopsId != null && viewStopsId.equals(String.valueOf(scheduleId));
        %>
        <div class="booking-card-actions">
          <form method="get" action="<%= request.getContextPath() %>/home.jsp" style="margin:0;">
            <input type="hidden" name="tab" value="explore">
            <input type="hidden" name="fromStationId" value="<%= fromStationIdSafe %>">
            <input type="hidden" name="toStationId" value="<%= toStationIdSafe %>">
            <input type="hidden" name="travelDate" value="<%= travelDateSafe %>">
            <input type="hidden" name="ticketType" value="<%= ticketType %>">
            <input type="hidden" name="sortBy" value="<%= sortBy %>">
            <% if (!stopsShown) { %>
              <input type="hidden" name="viewStops" value="<%= scheduleId %>">
            <% } %>
            <button type="submit" class="btn-outline"><%= stopsShown ? "Hide Stops" : "View Stops" %></button>
          </form>
          <% if ("oneway".equals(tripType)) { %>
          <form method="post" action="<%= request.getContextPath() %>/home.jsp" style="margin:0;">
            <input type="hidden" name="action" value="book">
            <input type="hidden" name="tab" value="explore">
            <input type="hidden" name="scheduleId" value="<%= scheduleId %>">
            <input type="hidden" name="originStationId" value="<%= searchFromTrimmed %>">
            <input type="hidden" name="destStationId" value="<%= searchToTrimmed %>">
            <input type="hidden" name="ticketType" value="<%= ticketType %>">
            <input type="hidden" name="fromStationId" value="<%= fromStationIdSafe %>">
            <input type="hidden" name="toStationId" value="<%= toStationIdSafe %>">
            <input type="hidden" name="travelDate" value="<%= travelDateSafe %>">
            <input type="hidden" name="sortBy" value="<%= sortBy %>">
            <button type="submit" class="btn-primary">Book this train</button>
          </form>
          <% } else if (!isReturnLegSearch) { %>
          <form method="get" action="<%= request.getContextPath() %>/home.jsp" style="margin:0;">
            <input type="hidden" name="tab" value="explore">
            <input type="hidden" name="fromStationId" value="<%= fromStationIdSafe %>">
            <input type="hidden" name="toStationId" value="<%= toStationIdSafe %>">
            <input type="hidden" name="travelDate" value="<%= travelDateSafe %>">
            <input type="hidden" name="returnDate" value="<%= returnDateSafe %>">
            <input type="hidden" name="tripType" value="roundtrip">
            <input type="hidden" name="ticketType" value="<%= ticketType %>">
            <input type="hidden" name="sortBy" value="<%= sortBy %>">
            <input type="hidden" name="outboundScheduleId" value="<%= scheduleId %>">
            <button type="submit" class="btn-primary">Select Outbound &rarr;</button>
          </form>
          <% } else { %>
          <form method="post" action="<%= request.getContextPath() %>/home.jsp" style="margin:0;">
            <input type="hidden" name="action" value="bookRoundTrip">
            <input type="hidden" name="tab" value="explore">
            <input type="hidden" name="outboundScheduleId" value="<%= outboundScheduleId %>">
            <input type="hidden" name="returnScheduleId" value="<%= scheduleId %>">
            <input type="hidden" name="ticketType" value="<%= ticketType %>">
            <input type="hidden" name="fromStationId" value="<%= fromStationIdSafe %>">
            <input type="hidden" name="toStationId" value="<%= toStationIdSafe %>">
            <input type="hidden" name="travelDate" value="<%= travelDateSafe %>">
            <input type="hidden" name="returnDate" value="<%= returnDateSafe %>">
            <input type="hidden" name="tripType" value="roundtrip">
            <input type="hidden" name="sortBy" value="<%= sortBy %>">
            <button type="submit" class="btn-primary">Book Round Trip</button>
          </form>
          <% } %>
        </div>
        <% if (stopsShown) { %>
          <div class="table-wrap" style="margin-top:16px;">
            <% if (stopDetails.isEmpty()) { %>
              <p style="color:var(--secondary); padding:12px 0;">Stop details haven't been added for this train yet.</p>
            <% } else { %>
            <table class="data-table">
              <thead><tr><th>#</th><th>Station</th><th>Arrival</th><th>Departure</th><th class="text-right">Fare from Origin</th></tr></thead>
              <tbody>
                <% for (String[] sd : stopDetails) { %>
                <tr>
                  <td><%= sd[0] %></td>
                  <td><%= sd[1].replace("&","&amp;").replace("<","&lt;").replace(">","&gt;") %>, <%= sd[2].replace("&","&amp;").replace("<","&lt;").replace(">","&gt;") %></td>
                  <td><%= sd[3] %></td>
                  <td><%= sd[4] %></td>
                  <td class="text-right">$<%= sd[5] %></td>
                </tr>
                <% } %>
              </tbody>
            </table>
            <% } %>
          </div>
        <% } %>
      </div>
                  <%
                      }
                  } catch (Exception e) {
                  }

                  if (resultCount == 0) {
                  %>
      <div class="empty-state">
        <span class="material-symbols-outlined">train</span>
        <div>
          <h3>No trains found</h3>
          <p>Try a different city or date.</p>
        </div>
      </div>
      <%
                  }
              }
          }
      %>
    </section>
  </section>

  <%
      String viewItineraryId = request.getParameter("viewItinerary");
      List<String[]> itineraryStops = new ArrayList<String[]>();
      if (viewItineraryId != null && viewItineraryId.length() > 0) {
          Connection itConn = null;
          PreparedStatement itStmt = null;
          ResultSet itRs = null;
          try {
              String url = "jdbc:mysql://db:3306/train_reservation";
              Class.forName("com.mysql.jdbc.Driver").newInstance();
              itConn = DriverManager.getConnection(url, "root", "rootpassword");

              itStmt = itConn.prepareStatement(
                  "SELECT s.schedule_id, tl.base_fare, td.discount_percent FROM Reservation r " +
                  "JOIN Schedule s ON r.schedule_id = s.schedule_id " +
                  "JOIN TransitLine tl ON s.transit_line_id = tl.transit_line_id " +
                  "JOIN TicketDiscount td ON td.ticket_type = r.ticket_type " +
                  "WHERE r.reservation_num = ? AND r.username = ?"
              );
              itStmt.setInt(1, Integer.parseInt(viewItineraryId));
              itStmt.setString(2, username);
              itRs = itStmt.executeQuery();

              if (itRs.next()) {
                  int itScheduleId = itRs.getInt("schedule_id");
                  double itBaseFare = itRs.getDouble("base_fare");
                  double itDiscount = itRs.getDouble("discount_percent");
                  itRs.close();
                  itStmt.close();

                  itStmt = itConn.prepareStatement(
                      "SELECT sta.name, sta.city, st.stop_order, st.arrival_datetime, st.departure_datetime " +
                      "FROM Stop st JOIN Station sta ON st.station_id = sta.station_id " +
                      "WHERE st.schedule_id = ? ORDER BY st.stop_order"
                  );
                  itStmt.setInt(1, itScheduleId);
                  itRs = itStmt.executeQuery();
                  List<Object[]> rawItStops = new ArrayList<Object[]>();
                  while (itRs.next()) {
                      rawItStops.add(new Object[] {
                          itRs.getString("name"), itRs.getString("city"), itRs.getInt("stop_order"),
                          itRs.getTimestamp("arrival_datetime"), itRs.getTimestamp("departure_datetime")
                      });
                  }
                  int itSegments = rawItStops.size() - 1;
                  double itPerSegment = (itSegments > 0) ? (itBaseFare / itSegments) : 0;
                  SimpleDateFormat itFmt = new SimpleDateFormat("h:mm a");
                  for (int i = 0; i < rawItStops.size(); i++) {
                      Object[] row = rawItStops.get(i);
                      Timestamp arr = (Timestamp) row[3];
                      Timestamp dep2 = (Timestamp) row[4];
                      double fareToHere = itPerSegment * i * (1 - (itDiscount / 100.0));
                      itineraryStops.add(new String[] {
                          String.valueOf(row[2]), (String) row[0], (String) row[1],
                          arr == null ? "\u2014" : itFmt.format(arr),
                          dep2 == null ? "\u2014" : itFmt.format(dep2),
                          String.format(java.util.Locale.US, "%.2f", fareToHere)
                      });
                  }
              }
          } catch (Exception e) {
          } finally {
              if (itRs != null)   try { itRs.close(); }   catch (Exception e) {}
              if (itStmt != null) try { itStmt.close(); } catch (Exception e) {}
              if (itConn != null) try { itConn.close(); } catch (Exception e) {}
          }
      }
  %>

  
  <section id="page-bookings" class="page<%= "bookings".equals(initialTab) ? " active" : "" %>">
    <div class="page-content">
      <div class="page-header">
        <h1 class="page-header-title">My Bookings</h1>
        <p class="page-header-subtitle">Manage your journeys with ease and precision.</p>
      </div>

      <% if (cancelError != null) { %>
      <div class="form-error" style="margin-bottom:var(--space-lg);"><%= cancelError.replace("&","&amp;").replace("<","&lt;").replace(">","&gt;") %></div>
      <% } %>

      <div class="tabs">
        <button class="tab tab-active" data-status="current">Current</button>
        <button class="tab" data-status="past">Past</button>
        <button class="tab" data-status="cancelled">Cancelled</button>
      </div>

      <div class="bookings-list">
        <%
        {
            String bookingsLoadError = null;
            int currentCount = 0;
            int pastCount = 0;
            int cancelledCount = 0;

            Connection conn = null;
            PreparedStatement stmt = null;
            ResultSet rs = null;

            try {
                String url = "jdbc:mysql://db:3306/train_reservation";
                Class.forName("com.mysql.jdbc.Driver").newInstance();
                conn = DriverManager.getConnection(url, "root", "rootpassword");

                String sql = "SELECT r.reservation_num, r.ticket_type, r.total_fare, r.linked_reservation_num, r.reservation_date, "
                           + "s.schedule_id, s.departure_datetime, s.train_id, tl.line_name, "
                           + "o.name AS o_name, d.name AS d_name, "
                           + "CASE WHEN r.status = 'cancelled' THEN 'cancelled' "
                           + "     WHEN s.departure_datetime < NOW() THEN 'past' "
                           + "     ELSE 'current' END AS booking_tab "
                           + "FROM Reservation r "
                           + "JOIN Schedule s ON r.schedule_id = s.schedule_id "
                           + "JOIN TransitLine tl ON s.transit_line_id = tl.transit_line_id "
                           + "JOIN Station o ON r.origin_station_id = o.station_id "
                           + "JOIN Station d ON r.dest_station_id = d.station_id "
                           + "WHERE r.username = ? "
                           + "ORDER BY s.departure_datetime DESC";
                stmt = conn.prepareStatement(sql);
                stmt.setString(1, username);

                rs = stmt.executeQuery();

                while (rs.next()) {
                    String bookingTab = rs.getString("booking_tab");
                    if ("current".equals(bookingTab)) { currentCount++; }
                    else if ("past".equals(bookingTab)) { pastCount++; }
                    else { cancelledCount++; }

                    int resNum = rs.getInt("reservation_num");
                    int resScheduleId = rs.getInt("schedule_id");
                    String ticketTypeVal = rs.getString("ticket_type");
                    double fare = rs.getDouble("total_fare");
                    String oName = rs.getString("o_name");
                    String dName = rs.getString("d_name");
                    int trainId = rs.getInt("train_id");
                    String lineName = rs.getString("line_name");
                    String lineNameSafe = (lineName == null) ? "" : lineName.replace("&","&amp;").replace("<","&lt;").replace(">","&gt;");
                    int linkedResNum = rs.getInt("linked_reservation_num");
                    boolean hasLinkedRes = !rs.wasNull();
                    Timestamp dep = rs.getTimestamp("departure_datetime");
                    Timestamp bookedOn = rs.getTimestamp("reservation_date");
                    String bookedOnLabel = "";
                    if (bookedOn != null) {
                        int bhr = bookedOn.getHours();
                        int bmi = bookedOn.getMinutes();
                        bookedOnLabel = monthNames[bookedOn.getMonth()] + " " + bookedOn.getDate() + ", " + (bookedOn.getYear() + 1900);
                    }

                    String dateLabel = "TBD";
                    if (dep != null) {
                        dateLabel = monthNames[dep.getMonth()] + " " + dep.getDate() + ", " + (dep.getYear() + 1900);
                    }

                    String oNameSafe = (oName == null) ? "" : oName.replace("&","&amp;").replace("<","&lt;").replace(">","&gt;");
                    String dNameSafe = (dName == null) ? "" : dName.replace("&","&amp;").replace("<","&lt;").replace(">","&gt;");
                    String hiddenClass = "current".equals(bookingTab) ? "" : " tab-hidden";
        %>
        <div class="booking-card tab-item<%= hiddenClass %>" data-tab="<%= bookingTab %>">
          <div class="booking-card-fields">
            <div class="booking-card-field">
              <span class="booking-card-label">Origin</span>
              <span class="booking-card-value"><%= oNameSafe %></span>
            </div>
            <div class="booking-card-field">
              <span class="booking-card-label">Destination</span>
              <span class="booking-card-value"><%= dNameSafe %></span>
            </div>
            <div class="booking-card-field">
              <span class="booking-card-label">Date of Travel</span>
              <span class="booking-card-value booking-card-value-date"><%= dateLabel %></span>
            </div>
            <div class="booking-card-field">
              <span class="booking-card-label">Booked On</span>
              <span class="booking-card-value booking-card-value-date"><%= bookedOnLabel %></span>
            </div>
          </div>
          <%
              boolean itineraryShown = viewItineraryId != null && viewItineraryId.equals(String.valueOf(resNum));
          %>
          <div class="booking-card-actions">
            <span class="booking-card-meta">#<%= resNum %> &middot; <%= lineNameSafe %> &middot; Train <%= trainId %> &middot; <%= ticketTypeVal %> &middot; $<%= String.format(java.util.Locale.US, "%.2f", fare) %><% if (hasLinkedRes) { %> &middot; Round Trip &harr; #<%= linkedResNum %><% } %></span>
            <form method="get" action="<%= request.getContextPath() %>/home.jsp" style="margin:0;">
              <input type="hidden" name="tab" value="bookings">
              <% if (!itineraryShown) { %>
                <input type="hidden" name="viewItinerary" value="<%= resNum %>">
              <% } %>
              <button type="submit" class="btn-text"><%= itineraryShown ? "Hide Itinerary" : "View Itinerary" %></button>
            </form>
            <% if ("current".equals(bookingTab)) { %>
            <form method="post" action="<%= request.getContextPath() %>/home.jsp" style="margin:0;" onsubmit="return confirm('Cancel this reservation?');">
              <input type="hidden" name="action" value="cancel">
              <input type="hidden" name="tab" value="bookings">
              <input type="hidden" name="reservationNum" value="<%= resNum %>">
              <button type="submit" class="btn-text">Cancel</button>
            </form>
            <% } %>
          </div>
          <% if (itineraryShown) { %>
            <div class="table-wrap" style="margin-top:16px;">
              <% if (itineraryStops.isEmpty()) { %>
                <p style="color:var(--secondary); padding:12px 0;">Stop details haven't been added for this train yet.</p>
              <% } else { %>
              <table class="data-table">
                <thead><tr><th>#</th><th>Station</th><th>Arrival</th><th>Departure</th><th class="text-right">Fare from Origin</th></tr></thead>
                <tbody>
                  <% for (String[] isd : itineraryStops) { %>
                  <tr>
                    <td><%= isd[0] %></td>
                    <td><%= isd[1].replace("&","&amp;").replace("<","&lt;").replace(">","&gt;") %>, <%= isd[2].replace("&","&amp;").replace("<","&lt;").replace(">","&gt;") %></td>
                    <td><%= isd[3] %></td>
                    <td><%= isd[4] %></td>
                    <td class="text-right">$<%= isd[5] %></td>
                  </tr>
                  <% } %>
                </tbody>
              </table>
              <% } %>
            </div>
          <% } %>
        </div>
        <%
                }
            } catch (Exception e) {
                bookingsLoadError = "We couldn't load your bookings: " + e.getMessage();
            } finally {
                if (rs != null)   try { rs.close(); }   catch (Exception e) {}
                if (stmt != null) try { stmt.close(); } catch (Exception e) {}
                if (conn != null) try { conn.close(); } catch (Exception e) {}
            }

            if (bookingsLoadError != null) {
        %>
        <div class="empty-state">
          <span class="material-symbols-outlined">error</span>
          <div><h3>Couldn't load bookings</h3><p><%= bookingsLoadError.replace("&","&amp;").replace("<","&lt;").replace(">","&gt;") %></p></div>
        </div>
        <%
            } else {
                if (currentCount == 0) {
        %>
        <div class="empty-state tab-item" data-tab="current">
          <span class="material-symbols-outlined">confirmation_number</span>
          <div><h3>No upcoming journeys</h3><p>Search for a train to book your next trip.</p></div>
        </div>
        <%
                }
                if (pastCount == 0) {
        %>
        <div class="empty-state tab-item tab-hidden" data-tab="past">
          <span class="material-symbols-outlined">history</span>
          <div><h3>No past journeys</h3><p>Your completed trips will show up here.</p></div>
        </div>
        <%
                }
                if (cancelledCount == 0) {
        %>
        <div class="empty-state tab-item tab-hidden" data-tab="cancelled">
          <span class="material-symbols-outlined">cancel</span>
          <div><h3>No cancelled reservations</h3></div>
        </div>
        <%
                }
            }
        }
        %>
      </div>

      <div class="new-journey">
        <button class="btn-outline" id="bookNewJourneyBtn">Book a New Journey</button>
      </div>
    </div>
  </section>

  
  <section id="page-support" class="page<%= "support".equals(initialTab) ? " active" : "" %>">
    <div class="page-content">
      <div class="page-header centered">
        <h1 class="page-header-title">How can we help?</h1>
        <p class="page-header-subtitle intro">Find answers to common questions or reach out to our dedicated support team for assistance with your journey.</p>
      </div>

      <div class="support-layout">
        
        <div class="support-main">
          <div class="card">
            <div class="card-header">
              <span class="material-symbols-outlined">quiz</span>
              <h2 class="card-title">Frequently Asked Questions</h2>
            </div>

            <div class="search-box">
              <input class="search-box-input" type="text" id="faqSearchInput" placeholder="Search help articles...">
            </div>

            <div class="faq-list" id="faqList">
              <%
              {
                  String faqLoadError = null;
                  int faqCount = 0;

                  Connection conn = null;
                  PreparedStatement stmt = null;
                  ResultSet rs = null;

                  try {
                      String url = "jdbc:mysql://db:3306/train_reservation";
                      Class.forName("com.mysql.jdbc.Driver").newInstance();
                      conn = DriverManager.getConnection(url, "root", "rootpassword");

                      String sql = "SELECT faq_id, question_text, answer_text "
                                 + "FROM FAQ "
                                 + "ORDER BY asked_at DESC LIMIT 20";
                      stmt = conn.prepareStatement(sql);
                      rs = stmt.executeQuery();

                      while (rs.next()) {
                          faqCount++;

                          int faqId = rs.getInt("faq_id");
                          String faqQuestion = rs.getString("question_text");
                          String faqAnswer = rs.getString("answer_text");

                          String faqQuestionSafe = (faqQuestion == null) ? "" : faqQuestion.replace("&","&amp;").replace("<","&lt;").replace(">","&gt;");
                          String faqAnswerSafe = (faqAnswer == null) ? "" : faqAnswer.replace("&","&amp;").replace("<","&lt;").replace(">","&gt;");
              %>
              <div class="faq-item">
                <button class="faq-item-question" onclick="toggleFaq('faq-<%= faqId %>')">
                  <span><%= faqQuestionSafe %></span>
                  <span class="material-symbols-outlined faq-item-icon" id="icon-faq-<%= faqId %>">expand_more</span>
                </button>
                <div class="faq-item-answer" id="faq-<%= faqId %>"><%= faqAnswerSafe %></div>
              </div>
              <%
                      }
                  } catch (Exception e) {
                      faqLoadError = "We couldn't load FAQs right now.";
                  } finally {
                      if (rs != null)   try { rs.close(); }   catch (Exception e) {}
                      if (stmt != null) try { stmt.close(); } catch (Exception e) {}
                      if (conn != null) try { conn.close(); } catch (Exception e) {}
                  }

                  if (faqLoadError != null) {
              %>
              <p style="font-size:14px; color:var(--secondary);"><%= faqLoadError %></p>
              <%
                  } else if (faqCount == 0) {
              %>
                  <p style="font-size:14px; color:var(--secondary);">No FAQs published yet. Send us a message below and we'll get back to you.</p>
              <%
                  }
              }
              %>
            </div>
          </div>

          <div class="card">
            <div class="card-header">
              <span class="material-symbols-outlined">mail</span>
              <h2 class="card-title">Contact Us</h2>
            </div>
            <form class="contact-form" method="post" action="<%= request.getContextPath() %>/home.jsp">
              <input type="hidden" name="action" value="askQuestion">
              <input type="hidden" name="tab" value="support">
              <div class="form-group">
                <label class="form-label" for="contact-subject">Subject</label>
                <select class="form-control" id="contact-subject" name="subject">
                  <option>Booking Inquiry</option>
                  <option>Refund Request</option>
                  <option>Technical Issue</option>
                  <option>General Feedback</option>
                </select>
              </div>
              <div class="form-group">
                <label class="form-label" for="contact-message">Message</label>
                <textarea class="form-control" id="contact-message" name="message" placeholder="How can we help you today?" rows="4" required></textarea>
              </div>
              <% if (questionError != null) { %>
              <div class="form-group">
                <div class="form-error"><%= questionError.replace("&","&amp;").replace("<","&lt;").replace(">","&gt;") %></div>
              </div>
              <% } %>
              <div class="form-actions">
                <button class="btn-send" type="submit">
                  Send Message
                  <span class="material-symbols-outlined">send</span>
                </button>
              </div>
            </form>
          </div>
        </div>

        
        <div class="support-aside">
          <div class="card support-cases-card">
            <div class="card-header">
              <span class="material-symbols-outlined">history</span>
              <h2 class="card-title">My Support Cases</h2>
            </div>

            <div class="support-cases">
              <%
              {
                  String questionsLoadError = null;
                  int caseIndex = 0;

                  Connection conn = null;
                  PreparedStatement stmt = null;
                  ResultSet rs = null;

                  try {
                      String url = "jdbc:mysql://db:3306/train_reservation";
                      Class.forName("com.mysql.jdbc.Driver").newInstance();
                      conn = DriverManager.getConnection(url, "root", "rootpassword");

                      String sql = "SELECT question_id, question_text, answer_text, asked_at "
                                 + "FROM Question WHERE customer_username = ? ORDER BY asked_at DESC";
                      stmt = conn.prepareStatement(sql);
                      stmt.setString(1, username);

                      rs = stmt.executeQuery();

                      while (rs.next()) {
                          caseIndex++;

                          int qId = rs.getInt("question_id");
                          String qText = rs.getString("question_text");
                          String aText = rs.getString("answer_text");
                          Timestamp askedAt = rs.getTimestamp("asked_at");
                          boolean answered = (aText != null && aText.trim().length() > 0);

                          String qTextSafe = (qText == null) ? "" : qText.replace("&","&amp;").replace("<","&lt;").replace(">","&gt;");
                          String aTextSafe = (aText == null) ? "" : aText.replace("&","&amp;").replace("<","&lt;").replace(">","&gt;");
                          String badgeClass = answered ? "badge-resolved" : "badge-open";
                          String badgeLabel = answered ? "Resolved" : "Open";
                          String extraClass = (caseIndex > 5) ? " tab-hidden case-extra" : "";

                          String caseDateLabel = "";
                          if (askedAt != null) {
                              caseDateLabel = monthNames[askedAt.getMonth()].substring(0, 3) + " " + askedAt.getDate() + ", " + (askedAt.getYear() + 1900);
                          }
              %>
              <div class="support-case<%= extraClass %>">
                <div class="support-case-header">
                  <h3 class="support-case-title">Case #<%= qId %></h3>
                  <span class="badge <%= badgeClass %>"><%= badgeLabel %></span>
                </div>
                <p class="support-case-description"><%= qTextSafe %></p>
                <% if (answered) { %>
                <div class="support-case-answer">
                  <span class="support-case-answer-label">Response from our team</span>
                  <p class="support-case-answer-text"><%= aTextSafe %></p>
                </div>
                <% } %>
                <div class="support-case-meta">
                  <span class="material-symbols-outlined">calendar_today</span>
                  <span class="support-case-date"><%= caseDateLabel %></span>
                </div>
              </div>

              <%
                      }
                  } catch (Exception e) {
                      questionsLoadError = "We couldn't load your support cases: " + e.getMessage();
                  } finally {
                      if (rs != null)   try { rs.close(); }   catch (Exception e) {}
                      if (stmt != null) try { stmt.close(); } catch (Exception e) {}
                      if (conn != null) try { conn.close(); } catch (Exception e) {}
                  }

                  if (questionsLoadError != null) {
              %>
              <p style="font-size:14px; color:var(--secondary);"><%= questionsLoadError.replace("&","&amp;").replace("<","&lt;").replace(">","&gt;") %></p>
              <%
                  } else if (caseIndex == 0) {
              %>
              <p style="font-size:14px; color:var(--secondary);">No support cases yet. Send us a message and we'll get back to you!</p>
              <%
                  }
              %>
            </div>

            <% if (caseIndex > 5) { %>
            <button class="view-all-link" id="viewAllCasesBtn">View All Message History</button>
            <% }
            }
            %>
          </div>
        </div>
      </div>
    </div>
  </section>


</main>

<script>
(function () {
  var navLinks = document.querySelectorAll('.main-nav a');
  var pages = document.querySelectorAll('.page');
  var stationLabelToId = {};
  var stationIdToLabel = {};
  <% for (String[] station : stationOptions) { %>
  stationLabelToId['<%= escapeHtml(station[1] + ", " + station[2]) %>'] = '<%= escapeHtml(station[0]) %>';
  stationIdToLabel['<%= escapeHtml(station[0]) %>'] = '<%= escapeHtml(station[1] + ", " + station[2]) %>';
  <% } %>
  var titles = {
    explore: 'Reserva - Home',
    bookings: 'My Bookings - Reserva Rail',
    support: 'Support | Reserva Rail'
  };

  function showPage(name) {
    pages.forEach(function (p) { p.classList.toggle('active', p.id === 'page-' + name); });
    navLinks.forEach(function (l) { l.classList.toggle('active', l.dataset.page === name); });
    if (titles[name]) { document.title = titles[name]; }
    window.scrollTo({ top: 0, behavior: 'smooth' });
  }

  navLinks.forEach(function (link) {
    link.addEventListener('click', function (e) {
      e.preventDefault();
      showPage(link.dataset.page);
    });
  });

  var brand = document.querySelector('.brand');
  if (brand) { brand.addEventListener('click', function () { showPage('explore'); }); }

  var tabs = document.querySelectorAll('.tabs .tab');
  tabs.forEach(function (tab) {
    tab.addEventListener('click', function () {
      tabs.forEach(function (t) { t.classList.remove('tab-active'); });
      tab.classList.add('tab-active');
      var status = tab.dataset.status;
      document.querySelectorAll('#page-bookings .tab-item').forEach(function (item) {
        item.classList.toggle('tab-hidden', item.dataset.tab !== status);
      });
    });
  });

  var bookNewBtn = document.getElementById('bookNewJourneyBtn');
  if (bookNewBtn) {
    bookNewBtn.addEventListener('click', function () { showPage('explore'); });
  }

  var fromStationInput = document.getElementById('fromStationId');
  var toStationInput = document.getElementById('toStationId');
  var fromStationIdValue = document.getElementById('fromStationIdValue');
  var toStationIdValue = document.getElementById('toStationIdValue');

  function syncStationField(inputEl, hiddenEl) {
    if (!inputEl || !hiddenEl) { return; }
    var trimmed = inputEl.value.trim();
    hiddenEl.value = stationLabelToId[trimmed] || '';
  }

  if (fromStationInput && fromStationIdValue) {
    if (fromStationIdValue.value && stationIdToLabel[fromStationIdValue.value]) {
      fromStationInput.value = stationIdToLabel[fromStationIdValue.value];
    }
    fromStationInput.addEventListener('input', function () { syncStationField(fromStationInput, fromStationIdValue); });
    fromStationInput.addEventListener('change', function () { syncStationField(fromStationInput, fromStationIdValue); });
    syncStationField(fromStationInput, fromStationIdValue);
  }

  if (toStationInput && toStationIdValue) {
    if (toStationIdValue.value && stationIdToLabel[toStationIdValue.value]) {
      toStationInput.value = stationIdToLabel[toStationIdValue.value];
    }
    toStationInput.addEventListener('input', function () { syncStationField(toStationInput, toStationIdValue); });
    toStationInput.addEventListener('change', function () { syncStationField(toStationInput, toStationIdValue); });
    syncStationField(toStationInput, toStationIdValue);
  }

  window.toggleFaq = function (id) {
    var answer = document.getElementById(id);
    var icon = document.getElementById('icon-' + id);
    var isOpen = answer.classList.toggle('open');
    icon.textContent = isOpen ? 'expand_less' : 'expand_more';
    icon.classList.toggle('open', isOpen);
  };

  var faqSearchInput = document.getElementById('faqSearchInput');
  if (faqSearchInput) {
    faqSearchInput.addEventListener('input', function () {
      var term = faqSearchInput.value.trim().toLowerCase();
      document.querySelectorAll('#faqList .faq-item').forEach(function (item) {
        var text = item.textContent.toLowerCase();
        item.style.display = (term === '' || text.indexOf(term) !== -1) ? '' : 'none';
      });
    });
  }

  var viewAllBtn = document.getElementById('viewAllCasesBtn');
  if (viewAllBtn) {
    viewAllBtn.addEventListener('click', function () {
      document.querySelectorAll('.support-case.case-extra').forEach(function (el) {
        el.classList.remove('tab-hidden');
      });
      viewAllBtn.style.display = 'none';
    });
  }

  var tripTypeSelect = document.getElementById('tripType');
  var returnDateGroup = document.getElementById('returnDateGroup');
  var returnDateInput = document.getElementById('returnDate');
  function applyTripType() {
    var isRoundTrip = tripTypeSelect.value === 'roundtrip';
    if (returnDateGroup) { returnDateGroup.style.display = isRoundTrip ? '' : 'none'; }
    if (returnDateInput) { returnDateInput.required = isRoundTrip; }
  }
  if (tripTypeSelect) {
    tripTypeSelect.addEventListener('change', applyTripType);
    applyTripType();
  }
})();
</script>

</body>
</html>
