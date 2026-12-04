const localHosts = ['localhost', '127.0.0.1', '[::1]'];

if (localHosts.includes(window.location.hostname)) {
  for (const link of document.querySelectorAll('[data-local-demo]')) {
    link.hidden = false;
  }
}
