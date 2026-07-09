<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%
  if (session.getAttribute("username") == null) {
    response.sendRedirect(request.getContextPath() + "/");
    return;
  }
%>
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Reserva - Home</title>
  <link href="https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600;700&display=swap" rel="stylesheet">
  <link href="https://fonts.googleapis.com/css2?family=Material+Symbols+Outlined:wght,FILL@100..700,0..1&display=swap" rel="stylesheet">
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
    }

    .material-symbols-outlined {
      font-variation-settings: 'FILL' 0, 'wght' 400, 'GRAD' 0, 'opsz' 24;
      vertical-align: middle;
    }

    .custom-shadow { box-shadow: 0px 4px 12px rgba(15, 23, 42, 0.08); }

    .hero-gradient {
      background: linear-gradient(180deg, rgba(19, 27, 46, 0.7) 0%, rgba(19, 27, 46, 0.3) 100%);
    }

    a { text-decoration: none; }

    header.top-nav {
      background-color: var(--surface);
      border-bottom: 1px solid var(--outline-variant);
      box-shadow: 0 1px 2px rgba(0,0,0,0.05);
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

    .brand {
      display: flex;
      align-items: center;
      gap: var(--space-sm);
    }

    .brand .material-symbols-outlined {
      color: var(--primary);
      font-size: 32px;
    }

    .brand .brand-name {
      font-size: 24px;
      line-height: 32px;
      font-weight: 700;
      color: var(--primary);
    }

    nav.main-nav {
      display: none;
      align-items: center;
      gap: var(--space-xl);
    }

    @media (min-width: 768px) {
      nav.main-nav { display: flex; }
    }

    nav.main-nav a {
      font-size: 14px;
      line-height: 20px;
      letter-spacing: 0.01em;
      font-weight: 500;
      color: var(--secondary);
      transition: color 0.15s, opacity 0.1s;
      padding-bottom: 4px;
    }

    nav.main-nav a.active {
      color: var(--primary);
      border-bottom: 2px solid var(--primary);
    }

    nav.main-nav a:hover { color: var(--primary); }
    nav.main-nav a:active { opacity: 0.8; }

    .nav-actions {
      display: flex;
      align-items: center;
      gap: var(--space-md);
    }

    .profile-btn {
      display: flex;
      align-items: center;
      gap: var(--space-sm);
      font-size: 14px;
      font-weight: 500;
      color: var(--on-surface-variant);
      background: none;
      border: none;
      cursor: pointer;
      padding: 4px var(--space-sm);
      border-radius: var(--radius-lg);
      transition: background-color 0.15s;
    }

    .profile-btn:hover { background-color: var(--surface-container-low); }

    .logout-btn {
      background: none;
      border: none;
      cursor: pointer;
      color: var(--on-surface-variant);
      transition: color 0.15s;
      display: inline-flex;
      align-items: center;
    }

    .logout-btn:hover { color: var(--primary); }

    .hero {
      position: relative;
      width: 100%;
      height: 540px;
      display: flex;
      align-items: center;
      justify-content: center;
    }

    .hero-bg {
      position: absolute;
      inset: 0;
      z-index: 0;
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

    .hero-text h1 {
      font-size: 48px;
      line-height: 56px;
      letter-spacing: -0.02em;
      font-weight: 700;
      margin: 0 0 var(--space-md) 0;
    }

    .hero-text p {
      font-size: 18px;
      line-height: 28px;
      margin: 0 0 var(--space-xl) 0;
      opacity: 0.9;
    }

    .search-card {
      background-color: #ffffff;
      padding: var(--space-lg);
      border-radius: var(--radius-xl);
      color: var(--on-surface);
    }

    .search-grid {
      display: grid;
      grid-template-columns: 1fr;
      gap: var(--space-md);
      align-items: end;
    }

    @media (min-width: 768px) {
      .search-grid { grid-template-columns: repeat(4, 1fr); }
    }

    .field {
      display: flex;
      flex-direction: column;
      gap: var(--space-xs);
    }

    .field label {
      font-size: 12px;
      line-height: 16px;
      letter-spacing: 0.05em;
      font-weight: 600;
      color: var(--secondary);
      text-transform: uppercase;
    }

    .input-wrap { position: relative; }

    .input-wrap .material-symbols-outlined {
      position: absolute;
      left: 12px;
      top: 50%;
      transform: translateY(-50%);
      color: var(--outline);
    }

    .input-wrap input {
      width: 100%;
      padding: 12px var(--space-md) 12px 40px;
      border: 1px solid var(--outline-variant);
      border-radius: var(--radius-lg);
      font-family: 'Inter', sans-serif;
      font-size: 16px;
      line-height: 24px;
      outline: none;
      transition: all 0.15s;
    }

    .input-wrap input:focus {
      box-shadow: 0 0 0 2px var(--primary-container);
      border-color: var(--primary);
    }

    .assistance-field {
      display: flex;
      align-items: center;
      height: 50px;
      padding-left: var(--space-md);
    }

    .assistance-label {
      display: flex;
      align-items: flex-start;
      cursor: pointer;
      gap: var(--space-sm);
    }

    .assistance-label input[type="checkbox"] {
      width: 20px;
      height: 20px;
      margin-top: 4px;
      border: 1px solid var(--outline-variant);
      border-radius: var(--radius);
      cursor: pointer;
    }

    .assistance-text {
      display: flex;
      flex-direction: column;
    }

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

    .search-actions {
      margin-top: var(--space-lg);
      display: flex;
      justify-content: flex-end;
    }

    .search-btn {
      background-color: var(--primary-container);
      color: var(--on-primary);
      font-size: 14px;
      font-weight: 500;
      letter-spacing: 0.01em;
      padding: var(--space-md) var(--space-2xl);
      border-radius: var(--radius-lg);
      border: none;
      cursor: pointer;
      display: flex;
      align-items: center;
      gap: var(--space-md);
      transition: opacity 0.15s, transform 0.1s;
    }

    .search-btn:hover { opacity: 0.9; }
    .search-btn:active { transform: scale(0.98); }

    .results-section {
      max-width: var(--max-width);
      margin: 0 auto;
      padding: var(--space-2xl) var(--gutter);
    }

    .results-section h2 {
      font-size: 24px;
      line-height: 32px;
      font-weight: 600;
      margin: 0 0 var(--space-md) 0;
      color: var(--on-surface);
    }

    .empty-state {
      display: flex;
      flex-direction: column;
      align-items: center;
      justify-content: center;
      padding: var(--space-2xl) 0;
      text-align: center;
      gap: var(--space-md);
    }

    .empty-state .material-symbols-outlined {
      color: var(--outline);
      font-size: 64px;
    }

    .empty-state h3 {
      font-size: 24px;
      line-height: 32px;
      font-weight: 600;
      margin: 0;
      color: var(--on-surface);
    }

    .empty-state p {
      font-size: 16px;
      line-height: 24px;
      margin: var(--space-xs) 0 0 0;
      color: var(--secondary);
    }

    main { flex-grow: 1; }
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
      <a class="active" href="#">Explore</a>
      <a href="#">My Bookings</a>
      <a href="#">Support</a>
    </nav>
    <div class="nav-actions">
      <button class="profile-btn">
        <span class="material-symbols-outlined">account_circle</span>
        <span><%= session.getAttribute("username") %></span>
      </button>
      <a class="logout-btn" href="<%= request.getContextPath() %>/logout.jsp">
        <span class="material-symbols-outlined">logout</span>
      </a>
    </div>
  </div>
</header>

<main>
  <section class="hero">
    <div class="hero-bg">
      <div class="hero-gradient" style="position:absolute; inset:0;"></div>
    </div>
    <div class="hero-content">
      <div class="hero-text">
        <h1>Find your next journey.</h1>
        <p>Seamless rail reservations for the professional traveler.</p>
      </div>

      <div class="search-card custom-shadow">
        <form>
          <div class="search-grid">
            <div class="field">
              <label for="fromCity">From</label>
              <div class="input-wrap">
                <span class="material-symbols-outlined">location_on</span>
                <input type="text" id="fromCity" name="fromCity" placeholder="Departure City">
              </div>
            </div>

            <div class="field">
              <label for="toCity">To</label>
              <div class="input-wrap">
                <span class="material-symbols-outlined">map</span>
                <input type="text" id="toCity" name="toCity" placeholder="Destination City">
              </div>
            </div>

            <div class="field">
              <label for="travelDate">Date</label>
              <div class="input-wrap">
                <span class="material-symbols-outlined">calendar_today</span>
                <input type="date" id="travelDate" name="travelDate">
              </div>
            </div>

            <div class="assistance-field">
              <label class="assistance-label">
                <input type="checkbox" name="specialAssistance" value="yes">
                <span class="assistance-text">
                                    <span class="main">Special Assistance</span>
                                    <span class="sub">Child/Senior/Disabled</span>
                                </span>
              </label>
            </div>
          </div>

          <div class="search-actions">
            <button type="button" class="search-btn">
              <span>Search for a Reservation</span>
              <span class="material-symbols-outlined">arrow_forward</span>
            </button>
          </div>
        </form>
      </div>
    </div>
  </section>

  <section class="results-section">
    <h2>Search Results</h2>
    <div class="empty-state">
      <span class="material-symbols-outlined">train</span>
      <div>
        <h3>No journeys searched yet</h3>
        <p>Enter your trip details above to find available trains.</p>
      </div>
    </div>
  </section>
</main>

<script>
  document.addEventListener('DOMContentLoaded', function () {
    var inputs = document.querySelectorAll('input');
    inputs.forEach(function (input) {
      input.addEventListener('focus', function () {
        var wrap = input.closest('.input-wrap');
        var icon = wrap ? wrap.querySelector('.material-symbols-outlined') : null;
        if (icon) icon.style.color = '#131b2e';
      });
      input.addEventListener('blur', function () {
        var wrap = input.closest('.input-wrap');
        var icon = wrap ? wrap.querySelector('.material-symbols-outlined') : null;
        if (icon) icon.style.color = '#76777d';
      });
    });
  });
</script>

</body>
</html>
