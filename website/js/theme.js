(function () {
  var KEY = 'luluna-theme';
  var root = document.documentElement;
  var btn = document.getElementById('themeToggle');

  function current() {
    return root.getAttribute('data-theme') === 'dark' ? 'dark' : 'light';
  }

  function apply(theme) {
    if (theme === 'dark') root.setAttribute('data-theme', 'dark');
    else root.removeAttribute('data-theme');
    try {
      localStorage.setItem(KEY, theme);
    } catch (e) { /* ignore */ }
    if (btn) {
      btn.setAttribute(
        'aria-label',
        theme === 'dark' ? 'Açık temaya geç' : 'Koyu temaya geç'
      );
    }
  }

  if (btn) {
    btn.addEventListener('click', function () {
      apply(current() === 'dark' ? 'light' : 'dark');
    });
    apply(current());
  }
})();
