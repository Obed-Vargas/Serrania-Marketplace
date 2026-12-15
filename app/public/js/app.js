/* Serranía Marketplace · interacciones ligeras, sin dependencias. */
(function () {
  'use strict';

  document.addEventListener('DOMContentLoaded', function () {
    var menuToggle = document.querySelector('.menu-toggle');
    var nav = document.getElementById('header-nav');
    if (menuToggle && nav) {
      menuToggle.addEventListener('click', function () {
        var open = nav.classList.toggle('is-open');
        menuToggle.setAttribute('aria-expanded', open ? 'true' : 'false');
      });
    }

    document.querySelectorAll('[data-dismiss]').forEach(function (btn) {
      btn.addEventListener('click', function () {
        var flash = btn.closest('.flash');
        if (flash) {
          flash.style.opacity = '0';
          flash.style.transform = 'translateY(-6px)';
          setTimeout(function () { flash.remove(); }, 220);
        }
      });
    });

    document.querySelectorAll('[data-confirm]').forEach(function (form) {
      form.addEventListener('submit', function (event) {
        if (!window.confirm(form.getAttribute('data-confirm'))) {
          event.preventDefault();
        }
      });
    });

    document.querySelectorAll('[data-password-toggle]').forEach(function (input) {
      var field = input.closest('.field');
      if (!field) return;
      var control = document.createElement('div');
      control.className = 'password-control';
      input.parentNode.insertBefore(control, input);
      control.appendChild(input);
      var button = document.createElement('button');
      button.className = 'password-toggle';
      button.type = 'button';
      button.textContent = 'Mostrar';
      button.setAttribute('aria-controls', input.id);
      button.setAttribute('aria-label', 'Mostrar contraseña');
      button.addEventListener('click', function () {
        var visible = input.type === 'password';
        input.type = visible ? 'text' : 'password';
        button.textContent = visible ? 'Ocultar' : 'Mostrar';
        button.setAttribute('aria-label', (visible ? 'Ocultar' : 'Mostrar') + ' contraseña');
      });
      control.appendChild(button);
    });

    document.querySelectorAll('[data-stepper]').forEach(function (stepper) {
      var input = stepper.querySelector('input');
      if (!input) return;
      var min = parseInt(input.getAttribute('min') || '1', 10);
      var max = parseInt(input.getAttribute('max') || '50', 10);
      stepper.querySelectorAll('button').forEach(function (btn) {
        btn.addEventListener('click', function () {
          var current = parseInt(input.value || '1', 10);
          var next = current + (btn.dataset.step === 'up' ? 1 : -1);
          if (Number.isNaN(next)) next = min;
          input.value = Math.min(max, Math.max(min, next));
          input.dispatchEvent(new Event('change', { bubbles: true }));
        });
      });
    });

    var tabsNav = document.querySelector('.tabs__nav');
    if (tabsNav) {
      tabsNav.querySelectorAll('button').forEach(function (button) {
        button.addEventListener('click', function () {
          var target = button.getAttribute('data-tab');
          tabsNav.querySelectorAll('button').forEach(function (b) {
            b.classList.toggle('is-active', b === button);
            b.setAttribute('aria-selected', b === button ? 'true' : 'false');
          });
          document.querySelectorAll('.tabs__panel').forEach(function (panel) {
            panel.classList.toggle('is-active', panel.id === target);
          });
        });
      });
    }

    var mainImage = document.getElementById('gallery-main');
    document.querySelectorAll('[data-gallery-thumb]').forEach(function (thumb) {
      thumb.addEventListener('click', function () {
        if (!mainImage) return;
        mainImage.src = thumb.getAttribute('data-src');
        document.querySelectorAll('[data-gallery-thumb]').forEach(function (t) {
          t.classList.toggle('is-active', t === thumb);
        });
      });
    });

    var revealItems = document.querySelectorAll('[data-reveal], .reveal');
    if (revealItems.length && 'IntersectionObserver' in window) {
      var observer = new IntersectionObserver(function (entries) {
        entries.forEach(function (entry) {
          if (entry.isIntersecting) {
            entry.target.classList.add('is-visible');
            observer.unobserve(entry.target);
          }
        });
      }, { rootMargin: '0px 0px -40px 0px', threshold: 0.08 });
      revealItems.forEach(function (item) { observer.observe(item); });
    } else {
      revealItems.forEach(function (item) { item.classList.add('is-visible'); });
    }

    document.querySelectorAll('form[data-autosubmit] select').forEach(function (select) {
      select.addEventListener('change', function () {
        select.form.submit();
      });
    });

    var password = document.querySelector('input[data-strength]');
    var meter = document.getElementById('password-strength');
    if (password && meter) {
      password.addEventListener('input', function () {
        var value = password.value;
        var score = 0;
        if (value.length >= 10) score++;
        if (/[A-ZÁÉÍÓÚÑ]/.test(value)) score++;
        if (/[a-záéíóúñ]/.test(value)) score++;
        if (/\d/.test(value)) score++;
        if (/[^A-Za-z0-9ÁÉÍÓÚÑáéíóúñ]/.test(value)) score++;
        var labels = ['Muy débil', 'Débil', 'Aceptable', 'Buena', 'Fuerte', 'Excelente'];
        meter.textContent = value ? labels[score] : '';
        meter.className = 'tiny ' + (score >= 4 ? 'badge badge--ok' : (score >= 2 ? 'badge badge--warn' : 'badge badge--bad'));
      });
    }

    var roleInputs = document.querySelectorAll('input[name="role"]');
    var artisanFields = document.getElementById('artisan-fields');
    function syncRole() {
      if (!artisanFields) return;
      var selected = document.querySelector('input[name="role"]:checked');
      artisanFields.classList.toggle('hidden', !selected || selected.value !== 'Artesano');
    }
    roleInputs.forEach(function (input) { input.addEventListener('change', syncRole); });
    syncRole();

    document.querySelectorAll('[data-copy]').forEach(function (btn) {
      btn.addEventListener('click', function () {
        var value = btn.getAttribute('data-copy');
        if (navigator.clipboard) {
          navigator.clipboard.writeText(value).then(function () {
            var original = btn.textContent;
            btn.textContent = 'Copiado';
            setTimeout(function () { btn.textContent = original; }, 1600);
          });
        }
      });
    });
  });
})();
