export default async function run(page, ui) {
  const log = [];
  const email = process.env.QA_EMAIL;
  const password = process.env.QA_PASSWORD;
  const dir = 'C:/Users/panin/project/swimease-backend/back-end/scripts';

  async function shot(name) {
    await page.screenshot({ path: `${dir}/${name}.png` });
    log.push('screenshot ' + name);
  }

  // Render dulu sampai canvas Flutter benar-benar ada.
  await page.waitForSelector('flutter-view, flt-glass-pane, canvas', { timeout: 60000 });
  await page.waitForTimeout(2500);

  // Aktifkan pohon aksesibilitas Flutter web supaya elemen semantik muncul.
  await page.evaluate(() => {
    const el = document.querySelector('flt-semantics-placeholder');
    if (el) el.click();
  });
  await page.waitForTimeout(1200);
  await shot('qa-a-login');

  // Isi email + password lewat elemen semantik (textbox).
  const boxes = page.locator('flt-semantics input, flt-semantics textarea, input');
  const n = await boxes.count();
  log.push('textbox count: ' + n);
  if (n >= 2) {
    await boxes.nth(0).click({ force: true });
    await page.keyboard.type(email, { delay: 15 });
    await boxes.nth(1).click({ force: true });
    await page.keyboard.type(password, { delay: 15 });
  }
  await page.waitForTimeout(400);
  await shot('qa-b-login-filled');

  const masuk = page.getByRole('button', { name: /masuk/i }).first();
  const hasBtn = await masuk.count();
  log.push('tombol Masuk: ' + hasBtn);
  if (hasBtn > 0) {
    await masuk.click({ timeout: 8000 }).catch((e) => log.push('klik Masuk: ' + e.message));
  } else if (n >= 2) {
    await page.keyboard.press('Enter');
  }
  await page.waitForTimeout(2500);
  await shot('qa-c-after-login');

  const hero = await page.evaluate(() => {
    const urls = performance
      .getEntriesByType('resource')
      .map((e) => e.name)
      .filter((u) => u.includes('res.cloudinary.com'));
    return { cloudinaryRequests: urls, imgCount: document.querySelectorAll('img').length };
  });
  log.push('hero: ' + JSON.stringify(hero));

  await page.waitForTimeout(2500);
  await shot('qa-d-home');

  // Nav pil mengambang: tab Profil (paling kanan).
  const vp = page.viewportSize();
  await page.mouse.click(vp.width * 0.5 + 135, vp.height - 32);
  await page.waitForTimeout(1800);
  await shot('qa-e-profile');

  const avatar = await page.evaluate(() => {
    const urls = performance
      .getEntriesByType('resource')
      .map((e) => e.name)
      .filter((u) => u.includes('c_fill,w_400'));
    return urls;
  });
  log.push('avatar requests: ' + JSON.stringify(avatar));

  return { log };
}
