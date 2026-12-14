const button = document.querySelector('#language');
const page = document.documentElement;
function setLanguage(language) {
  page.lang = language;
  page.dataset.language = language;
  button.textContent = language === 'my' ? 'English' : 'မြန်မာ';
  button.lang = language === 'my' ? 'en' : 'my';
  document.querySelectorAll('a[href^="/"]').forEach(link => {
    const url = new URL(link.href);
    if (language === 'en') url.searchParams.set('lang', 'en');
    else url.searchParams.delete('lang');
    link.href = url.href;
  });
}
setLanguage(new URLSearchParams(location.search).get('lang') === 'en' ? 'en' : 'my');
button.hidden = false;
button.onclick = () => setLanguage(page.lang === 'my' ? 'en' : 'my');
