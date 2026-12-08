export default async function run(page, ui) {
  const results = {};
  const shot = async (name) => {
    await page.screenshot({ path: `qa/${name}.png`, fullPage: false });
  };
  const settle = async (ms = 1200) => {
    await page.waitForTimeout(ms);
  };

  // 1. Launcher
  await settle(2500);
  results.launcher = await ui.snapshot({ full: true });
  await shot('01-launcher');

  // 2. Buka aplikasi pelanggan
  await ui.click((await ui.snapshot()).match(/@(e\d+) button "Aplikasi pelanggan"/)?.[1]);
  await settle();
  results.customerLogin = await ui.snapshot();
  await shot('02-customer-login');
  return results;
}
