const copyButton = document.querySelector('.copy-email');
const emailLink = document.querySelector('.contact-email');
const copyStatus = document.querySelector('.copy-status');

if (copyButton && emailLink && copyStatus && navigator.clipboard?.writeText) {
  copyButton.hidden = false;
  copyButton.addEventListener('click', async () => {
    try {
      await navigator.clipboard.writeText(emailLink.textContent.trim());
      copyStatus.textContent = 'email copied';
    } catch {
      copyStatus.textContent = 'select the email address to copy it, or click it to open your email app.';
    }
  });
}
