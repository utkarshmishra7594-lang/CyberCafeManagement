// =============================================================================
// Cyber Cafe Management System - Frontend Client Scripts
// Features: Real-time clock, duration auto-calculator, mobile menu, confirmations
// =============================================================================

document.addEventListener("DOMContentLoaded", function () {
  // 1. Digital Real-Time Clock
  const clockEl = document.getElementById("liveClock");
  if (clockEl) {
    function updateClock() {
      const now = new Date();
      clockEl.textContent = now.toLocaleTimeString();
    }
    updateClock();
    setInterval(updateClock, 1000);
  }

  // 2. Mobile Sidebar Toggle
  const toggleBtn = document.getElementById("menuToggle");
  const sidebar = document.querySelector(".sidebar");
  if (toggleBtn && sidebar) {
    toggleBtn.addEventListener("click", function () {
      sidebar.classList.toggle("open");
    });

    // Close when clicking outside on mobile
    document.addEventListener("click", function (e) {
      if (!sidebar.contains(e.target) && !toggleBtn.contains(e.target) && sidebar.classList.contains("open")) {
        sidebar.classList.remove("open");
      }
    });
  }

  // 3. Auto-Dismiss Flash Alerts after 5 seconds
  const alerts = document.querySelectorAll(".alert");
  alerts.forEach(function (alert) {
    const closeBtn = alert.querySelector(".alert-close");
    if (closeBtn) {
      closeBtn.addEventListener("click", function () {
        alert.style.opacity = "0";
        setTimeout(() => alert.remove(), 250);
      });
    }
    setTimeout(function () {
      alert.style.opacity = "0";
      setTimeout(() => alert.remove(), 250);
    }, 6000);
  });

  // 4. Safe Delete and Destructive Action Confirmations
  const confirmForms = document.querySelectorAll("form[data-confirm]");
  confirmForms.forEach(function (form) {
    form.addEventListener("submit", function (e) {
      const msg = form.getAttribute("data-confirm") || "Are you sure you want to perform this action?";
      if (!confirm(msg)) {
        e.preventDefault();
      }
    });
  });

  // 5. Client-Side Input Validation Helper
  const forms = document.querySelectorAll("form.needs-validation");
  forms.forEach(function (form) {
    form.addEventListener("submit", function (e) {
      const phoneInput = form.querySelector('input[type="tel"], input[name="phone"]');
      if (phoneInput && phoneInput.value.trim()) {
        const phoneRegex = /^[0-9]{7,15}$/;
        if (!phoneRegex.test(phoneInput.value.trim())) {
          alert("Please enter a valid numeric phone number (7 to 15 digits).");
          phoneInput.focus();
          e.preventDefault();
          return false;
        }
      }
    });
  });
});
