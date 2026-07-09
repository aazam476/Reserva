<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ page import="java.sql.*" %>
<%
    if (session.getAttribute("username") != null) {
        response.sendRedirect("home.jsp");
        return;
    }

    String loginError = null;

    if ("POST".equalsIgnoreCase(request.getMethod())) {
        String username = request.getParameter("username");
        String password = request.getParameter("password");

        Connection conn = null;
        PreparedStatement stmt = null;
        ResultSet rs = null;

        try {
            Class.forName("com.mysql.jdbc.Driver").newInstance();

            String url = "jdbc:mysql://db:3306/train_reservation";
            conn = DriverManager.getConnection(url, "root", "rootpassword");

            String sql = "SELECT * FROM Customer WHERE username = ? AND password = ?";
            stmt = conn.prepareStatement(sql);
            stmt.setString(1, username);
            stmt.setString(2, password);

            rs = stmt.executeQuery();

            if (rs.next()) {
                session.setAttribute("username", rs.getString("username"));
                session.setAttribute("firstname", rs.getString("firstname"));
                response.sendRedirect("home.jsp");
                return;
            } else {
                loginError = "Invalid username or password.";
            }

        } catch (Exception e) {
            loginError = "Login failed: " + e.getMessage();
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
    <title>Sign In - Reserva</title>
    <link href="https://fonts.googleapis.com/css2?family=Material+Symbols+Outlined:wght,FILL@100..700,0..1&display=swap" rel="stylesheet">
    <link href="https://fonts.googleapis.com/css2?family=Inter:wght@100..900&display=swap" rel="stylesheet">
    <style>
        :root {
            --primary: #000000;
            --on-primary: #ffffff;
            --primary-container: #131b2e;
            --on-primary-container: #7c839b;
            --primary-fixed: #dae2fd;
            --on-primary-fixed-variant: #3f465c;
            --surface: #f9f9ff;
            --surface-container-lowest: #ffffff;
            --surface-container-low: #f0f3ff;
            --surface-container: #e7eeff;
            --surface-variant: #d8e3fb;
            --on-surface: #111c2d;
            --on-surface-variant: #45464d;
            --secondary: #505f76;
            --outline: #76777d;
            --outline-variant: #c6c6cd;
        }

        * { box-sizing: border-box; }

        body {
            margin: 0;
            min-height: 100vh;
            display: flex;
            align-items: center;
            justify-content: center;
            font-family: 'Inter', sans-serif;
            background: radial-gradient(circle at top left, #f0f3ff 0%, #f9f9ff 50%, #e7eeff 100%);
            padding: 16px;
        }

        main {
            width: 100%;
            max-width: 1152px;
            margin: 0 auto;
            display: flex;
            min-height: 600px;
            background-color: var(--surface-container-lowest);
            border-radius: 8px;
            overflow: hidden;
            box-shadow: 0 20px 25px -5px rgba(0,0,0,0.1), 0 8px 10px -6px rgba(0,0,0,0.1);
            border: 1px solid rgba(198,198,205,0.3);
        }

        @media (max-width: 768px) {
            main { flex-direction: column; }
        }

        .info-panel {
            width: 50%;
            padding: 64px;
            background-color: var(--primary-container);
            color: var(--on-primary);
            display: flex;
            flex-direction: column;
            justify-content: center;
            position: relative;
            overflow: hidden;
        }

        @media (max-width: 768px) {
            .info-panel { width: 100%; padding: 24px; }
        }

        .info-panel::before {
            content: "";
            position: absolute;
            inset: 0;
            background: linear-gradient(to bottom right, var(--primary-container), var(--on-surface-variant));
            opacity: 0.2;
            pointer-events: none;
        }

        .info-panel .glow {
            position: absolute;
            top: -96px;
            left: -96px;
            width: 256px;
            height: 256px;
            background: var(--primary);
            border-radius: 50%;
            filter: blur(64px);
            opacity: 0.1;
        }

        .info-content { position: relative; z-index: 10; }

        .brand {
            display: flex;
            align-items: center;
            gap: 8px;
            margin-bottom: 24px;
        }

        .brand .material-symbols-outlined {
            color: var(--primary-fixed);
            font-size: 36px;
        }

        .brand span.name {
            font-size: 24px;
            line-height: 32px;
            font-weight: 700;
            letter-spacing: -0.01em;
        }

        .info-content h2 {
            font-size: 32px;
            line-height: 40px;
            letter-spacing: -0.01em;
            font-weight: 600;
            margin: 0 0 16px 0;
        }

        @media (min-width: 769px) {
            .info-content h2 { font-size: 48px; line-height: 56px; letter-spacing: -0.02em; font-weight: 700; }
        }

        .info-content > p {
            font-size: 18px;
            line-height: 28px;
            color: var(--on-primary-container);
            opacity: 0.9;
            max-width: 448px;
            margin: 0 0 40px 0;
        }

        .feature-list {
            list-style: none;
            margin: 0;
            padding: 0;
            display: flex;
            flex-direction: column;
            gap: 24px;
        }

        .feature-list li {
            display: flex;
            align-items: flex-start;
            gap: 16px;
        }

        .feature-icon {
            width: 40px;
            height: 40px;
            border-radius: 50%;
            background: rgba(218,226,253,0.2);
            display: flex;
            align-items: center;
            justify-content: center;
            flex-shrink: 0;
        }

        .feature-icon .material-symbols-outlined {
            color: var(--primary-fixed);
        }

        .feature-list h4 {
            font-size: 14px;
            line-height: 20px;
            letter-spacing: 0.01em;
            font-weight: 700;
            margin: 0 0 4px 0;
        }

        .feature-list p {
            font-size: 12px;
            line-height: 16px;
            letter-spacing: 0.05em;
            font-weight: 600;
            color: var(--on-primary-container);
            opacity: 0.8;
            margin: 0;
        }

        .form-panel {
            width: 50%;
            padding: 64px;
            display: flex;
            flex-direction: column;
            justify-content: center;
            align-items: center;
            background-color: var(--surface-container-lowest);
        }

        @media (max-width: 768px) {
            .form-panel { width: 100%; padding: 24px; }
        }

        .form-wrapper {
            max-width: 400px;
            width: 100%;
            margin: 0 auto;
        }

        .login-card {
            box-shadow: 0px 4px 12px rgba(15, 23, 42, 0.08);
            border-top: 4px solid var(--primary);
            border-radius: 8px;
            padding: 24px;
        }

        @media (min-width: 769px) {
            .login-card { padding: 16px 24px; }
        }

        .card-header {
            margin-bottom: 40px;
            text-align: center;
        }

        .card-header h3 {
            font-size: 32px;
            line-height: 40px;
            letter-spacing: -0.01em;
            color: var(--on-surface);
            font-weight: 700;
            margin: 0 0 4px 0;
        }

        .card-header p {
            font-size: 16px;
            line-height: 24px;
            color: var(--on-surface-variant);
            margin: 0;
        }

        form { display: flex; flex-direction: column; gap: 24px; }

        .field-group { display: flex; flex-direction: column; gap: 8px; }

        .field-group label {
            font-size: 14px;
            line-height: 20px;
            letter-spacing: 0.01em;
            color: var(--on-surface-variant);
            display: block;
        }

        .input-wrap { position: relative; }

        .input-wrap input {
            width: 100%;
            height: 48px;
            padding: 0 16px;
            font-size: 16px;
            font-family: 'Inter', sans-serif;
            border: 1px solid var(--outline-variant);
            border-radius: 6px;
            background-color: var(--surface);
            color: var(--on-surface);
        }

        .input-wrap input::placeholder { color: var(--outline); }

        .input-wrap input:focus {
            outline: none;
            box-shadow: 0 0 0 2px var(--primary);
            border-color: var(--primary);
        }

        .toggle-visibility {
            position: absolute;
            right: 16px;
            top: 50%;
            transform: translateY(-50%);
            background: none;
            border: none;
            color: var(--outline);
            cursor: pointer;
            display: flex;
            align-items: center;
            padding: 0;
        }

        .toggle-visibility:hover { color: var(--on-surface-variant); }

        .submit-btn {
            width: 100%;
            height: 48px;
            background-color: var(--primary);
            color: var(--on-primary);
            font-size: 14px;
            font-weight: 500;
            letter-spacing: 0.01em;
            border: none;
            border-radius: 6px;
            cursor: pointer;
            display: flex;
            align-items: center;
            justify-content: center;
            box-shadow: 0 1px 2px rgba(0,0,0,0.05);
            transition: opacity 0.15s, transform 0.1s;
        }

        .submit-btn:hover { opacity: 0.9; }
        .submit-btn:active { transform: scale(0.98); }

        .forgot-link {
            text-align: center;
            padding-top: 16px;
        }

        .forgot-link a {
            font-size: 14px;
            font-weight: 500;
            color: var(--secondary);
            text-decoration: none;
        }

        .forgot-link a:hover { color: var(--primary); }

        .footer-icons {
            margin-top: 40px;
            text-align: center;
        }

        .footer-icons .icon-row {
            display: flex;
            justify-content: center;
            gap: 8px;
            opacity: 0.1;
            filter: grayscale(1);
        }
    </style>
</head>
<body>
<main>

    <section class="info-panel">
        <div class="glow"></div>
        <div class="info-content">
            <div class="brand">
                <span class="material-symbols-outlined">train</span>
                <span class="name">Reserva</span>
            </div>
            <h2>Reserving a Train Seat?</h2>
            <p>Reserva is your all-in-one portal for your one-to-many train reservations.</p>

            <ul class="feature-list">
                <li>
                    <div class="feature-icon"><span class="material-symbols-outlined">search</span></div>
                    <div>
                        <h4>Search</h4>
                        <p>Find the best routes and times across Europe.</p>
                    </div>
                </li>
                <li>
                    <div class="feature-icon"><span class="material-symbols-outlined">confirmation_number</span></div>
                    <div>
                        <h4>Book</h4>
                        <p>Reserve your seat on thousands of routes daily.</p>
                    </div>
                </li>
                <li>
                    <div class="feature-icon"><span class="material-symbols-outlined">cancel</span></div>
                    <div>
                        <h4>Cancel</h4>
                        <p>Change your plans with a few simple clicks.</p>
                    </div>
                </li>
            </ul>
        </div>
    </section>

    <section class="form-panel">
        <div class="form-wrapper">
            <div class="login-card">
                <div class="card-header">
                    <h3>Sign In</h3>
                    <p>Welcome back to your journey</p>
                </div>

                <%
                    if (loginError != null) {
                %>
                <div style="background-color:#ffdad6; color:#ba1a1a; padding:12px 16px; border-radius:6px; font-size:14px; margin-bottom:16px; text-align:center;">
                    <%= loginError %>
                </div>
                <%
                    }
                %>

                <form action="index.jsp" method="post">
                    <div class="field-group">
                        <label for="username">Username</label>
                        <div class="input-wrap">
                            <input type="text" id="username" name="username" placeholder="jdoe" required>
                        </div>
                    </div>

                    <div class="field-group">
                        <label for="password">Password</label>
                        <div class="input-wrap">
                            <input type="password" id="password" name="password" placeholder="••••••••" required>
                            <button type="button" class="toggle-visibility" id="toggleBtn">
                                <span class="material-symbols-outlined" style="font-size:20px;">visibility</span>
                            </button>
                        </div>
                    </div>

                    <div>
                        <button type="submit" class="submit-btn">Sign In</button>
                    </div>

                    <div class="forgot-link">
                        <span style="color:var(--on-surface-variant);">Don't have an account? </span><a href="#">Create Account</a>
                    </div>
                </form>
            </div>

        </div>
    </section>

</main>

<script>
    document.addEventListener('DOMContentLoaded', function () {
        var toggleBtn = document.getElementById('toggleBtn');
        var passwordInput = document.getElementById('password');

        if (toggleBtn && passwordInput) {
            toggleBtn.addEventListener('click', function () {
                var isPassword = passwordInput.getAttribute('type') === 'password';
                passwordInput.setAttribute('type', isPassword ? 'text' : 'password');
                toggleBtn.querySelector('span').textContent = isPassword ? 'visibility_off' : 'visibility';
            });
        }
    });
</script>
</body>
</html>
