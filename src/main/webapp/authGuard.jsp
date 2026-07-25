<%

    String reservaCurrentPage = (String) request.getAttribute("reservaCurrentPage");
    if (reservaCurrentPage == null) {
        reservaCurrentPage = "";
    }

    String reservaUsername = (String) session.getAttribute("username");
    String reservaUserType = (String) session.getAttribute("userType");

    String reservaTargetPage;
    if (reservaUsername == null) {
        reservaTargetPage = "index.jsp";
    } else if ("a".equals(reservaUserType)) {
        reservaTargetPage = "admin.jsp";
    } else if ("e".equals(reservaUserType)) {
        reservaTargetPage = "employee.jsp";
    } else {
        reservaTargetPage = "home.jsp";
    }

    if (!reservaCurrentPage.equals(reservaTargetPage)) {
        response.sendRedirect(request.getContextPath() + "/" + reservaTargetPage);
        return;
    }
%>
