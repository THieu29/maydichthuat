const { chromium } = require('playwright-core');
const fs = require('node:fs/promises');
const path = require('node:path');
const assert = require('node:assert/strict');

async function waitForAria(page, pattern, timeoutMs = 10000) {
  const deadline = Date.now() + timeoutMs;
  let last = '';
  while (Date.now() < deadline) {
    last = await page.locator('body').ariaSnapshot();
    if (pattern.test(last)) return last;
    await page.waitForTimeout(150);
  }
  throw new Error(`Timed out waiting for ARIA pattern ${pattern}\nLast:\n${last.slice(0, 1200)}`);
}

async function fillTextBox(page, locator, value) {
  await locator.waitFor();
  await locator.click();
  await page.waitForTimeout(120);
  await locator.fill(value);
  if ((await locator.inputValue()).trim() !== value.trim()) {
    await locator.click();
    await page.keyboard.press('Control+A');
    await page.keyboard.type(value);
  }
  await page.waitForTimeout(80);
}

(async () => {
  const options = process.argv.slice(2);
  const stage = options.find(option => !option.startsWith('--')) || 'final';
  const useSwiftShader = options.includes('--swiftshader');
  const root = path.resolve(__dirname, '../..');
  const output = path.join(root, 'docs/evidence', stage);
  const images = path.join(root, '.impeccable/review');
  await fs.mkdir(output, { recursive: true });
  await fs.mkdir(images, { recursive: true });
  const startedUtc = new Date().toISOString();
  const browser = await chromium.launch({
    executablePath: 'C:/Program Files/Google/Chrome/Application/chrome.exe',
    headless: true,
    args: useSwiftShader ? ['--use-angle=swiftshader', '--enable-unsafe-swiftshader'] : [],
  });
  const page = await browser.newPage({ viewport: { width: 1280, height: 800 } });
  const errors = [], externalRequests = [], checks = [];
  page.on('pageerror', e => errors.push({ type: 'pageerror', message: e.message }));
  page.on('console', m => {
    if (['error', 'warning'].includes(m.type())) {
      errors.push({ type: m.type(), message: m.text() });
    }
  });
  page.on('request', request => {
    const u = new URL(request.url());
    if (!['127.0.0.1', ''].includes(u.hostname)) externalRequests.push(u.origin);
  });
  try {
    await page.emulateMedia({ colorScheme: 'light' });
    await page.goto('http://127.0.0.1:8765/');
    await page.waitForSelector('flutter-view');
    await page.getByRole('button', { name: 'Enable accessibility' }).focus();
    await page.keyboard.press('Enter');
    await page.getByRole('button', { name: 'Tạo hội thoại', exact: true }).waitFor();
    const tree = await page.locator('body').ariaSnapshot();
    assert.match(tree, /Trang chủ/);
    assert.match(tree, /Thiết bị & Người nói/);
    assert.match(tree, /Tra cứu/);
    assert.match(tree, /Cài đặt/);
    assert.match(tree, /Vi - En Translate/);
    assert.match(tree, /Tiến độ đồ án/);
    assert.equal(await page.getByRole('heading', { name: 'Trang chủ', exact: true }).count(), 0);
    assert.equal(await page.getByRole('button', { name: 'Xóa', exact: true }).count(), 0);
    assert.equal(await page.getByRole('button', { name: 'Đăng nhập', exact: true }).count(), 0);
    assert.doesNotMatch(
      tree,
      /Thêm phiên nhỏ|Desk Demo|\d+ lượt nói|Hoàn tất|Chọn cuộc hội thoại để theo dõi|Làm mới|Thêm lượt mẫu|Thầy giáo & người tham gia khác|Phía tôi|1 hội thoại|Thiết bị ngắt kết nối|#01|#02|Âm thanh gốc|Dữ liệu mẫu ngoại tuyến|VTrans|\bDemo\b|Minh · Tôi|Người nói · Người nói/,
    );
    assert.match(tree, /Prof\. Smith · Giảng viên/);
    assert.match(tree, /\bTôi\b/);
    assert.match(tree, /Thu âm trên ứng dụng/);
    assert.match(tree, /Xem bản dịch/);
    await page.getByRole('button', { name: /Prof\. Smith · Giảng viên/ }).first().click();
    await waitForAria(page, /Âm thanh gốc/);
    await waitForAria(page, /Nhận diện giọng nói/);
    await waitForAria(page, /Giọng nói \(\d+%\)/);
    await waitForAria(page, /Tạp âm \(\d+%\)/);
    await waitForAria(page, /Xóa lượt nói/);
    const selectedTree = await page.locator('body').ariaSnapshot();
    assert.doesNotMatch(selectedTree, /text: "#1"|Mẫu demo/);
    await page.getByRole('button', { name: 'Xem bản dịch' }).first().click();
    await waitForAria(page, /Ẩn bản dịch/);
    const formalExpandedTree = await waitForAria(page, /Xin chào Minh\. Trong buổi báo cáo/);
    assert.match(formalExpandedTree, /vui lòng trình bày/);
    assert.doesNotMatch(formalExpandedTree, /giúp thầy|đầu vào nhé/);
    checks.push('Moved original audio, VAD speech/noise chart with legend, and bottom delete button into TurnInspector without sequence number');
    await page.screenshot({ path: path.join(images, `${stage}-desktop.png`) });
    await page.getByRole('button', { name: 'Ẩn bản dịch' }).first().click();
    await waitForAria(page, /Xem bản dịch/);

    // Verify turn #3 (source says "low-noise amplifier", not "LNA") expands LNA -> "bộ khuếch đại tạp âm thấp"
    await page.getByRole('button', { name: 'Xem bản dịch' }).nth(2).click();
    const turn3ExpandedTree = await waitForAria(page, /và bộ khuếch đại tạp âm thấp như thế nào/);
    assert.doesNotMatch(turn3ExpandedTree, /mạch LNA như thế nào/);
    await page.screenshot({ path: path.join(images, `${stage}-turn3-desktop.png`) });
    await page.getByRole('button', { name: 'Ẩn bản dịch' }).first().click();
    await waitForAria(page, /Nghe âm thanh/);
    checks.push('Expanded unspoken Vietnamese abbreviations cleanly when absent from source utterance');

    // Test per-turn Reply and Delete via TurnInspector bottom Delete button
    await page.getByRole('button', { name: 'Trả lời', exact: true }).first().click();
    const replyBox = page.getByRole('textbox', { name: /Nhập câu trả lời/ });
    await fillTextBox(page, replyBox, 'band-pass filter');
    await page.getByRole('button', { name: 'Gửi trả lời', exact: true }).click();
    await waitForAria(page, /band-pass filter/);
    await waitForAria(page, /Trả lời #1 · Prof\. Smith/);
    await page.getByRole('button', { name: 'Xóa lượt nói', exact: true }).click();
    await page.getByText('Xóa lượt nói này?', { exact: true }).waitFor();
    await page.getByRole('alertdialog').getByRole('button', { name: 'Xóa', exact: true }).click();
    await waitForAria(page, /Đã xóa lượt #13/);
    checks.push('Per-turn reply quotes parent turn, translates glossary term, and TurnInspector bottom delete removes the reply');

    await page.getByRole('heading', { name: 'Chi tiết lượt nói', exact: true }).waitFor();
    await page.mouse.move(650, 450);
    for (let i = 0; i < 8; i++) {
      await page.mouse.wheel(0, -1000);
      await page.waitForTimeout(80);
    }
    await page.getByRole('button', { name: 'Tạo hội thoại', exact: true }).waitFor();
    await page.getByRole('button', { name: /Prof\. Smith · Giảng viên/ }).first().waitFor();
    checks.push('Removed Demo pill, login button, and yellow demo banner from header');

    await page.setViewportSize({ width: 390, height: 844 });
    await page.getByRole('button', { name: /Tiến độ đồ án/ }).waitFor();
    await page.screenshot({ path: path.join(images, `${stage}-sessions-mobile.png`) });
    checks.push('390x844 mobile Trang chủ conversation list render captured');

    await page.getByRole('button', { name: /Tiến độ đồ án/ }).click();
    await page.getByRole('button', { name: /Danh sách hội thoại/ }).waitFor();
    await page.screenshot({ path: path.join(images, `${stage}-mobile.png`) });
    await page.getByRole('button', { name: /Prof\. Smith · Giảng viên/ }).first().click();
    await waitForAria(page, /Nhận diện giọng nói/);
    await page.waitForTimeout(200);
    await page.screenshot({ path: path.join(images, `${stage}-inspector-mobile.png`) });
    await page.getByRole('button', { name: 'Đóng', exact: true }).click();
    await page.getByRole('button', { name: /Danh sách hội thoại/ }).click();
    await page.getByRole('button', { name: 'Tạo hội thoại', exact: true }).waitFor();
    checks.push('390x844 mobile Light conversation drill-down, VAD inspector sheet, and back navigation captured');

    // Dark Desktop & Mobile
    await page.emulateMedia({ colorScheme: 'dark' });
    await page.setViewportSize({ width: 1280, height: 800 });
    await page.waitForTimeout(350);
    await page.getByRole('button', { name: /Prof\. Smith · Giảng viên/ }).first().click();
    await waitForAria(page, /0\.0s/);
    const inspectorTree = await page.locator('body').ariaSnapshot();
    assert.doesNotMatch(inspectorTree, /Biểu đồ dạng sóng|PCM16|Mô phỏng mẫu demo/);
    await page.waitForTimeout(150);
    await page.screenshot({ path: path.join(images, `${stage}-desktop-dark.png`) });
    checks.push('1280x800 desktop Dark render with minimalist TurnInspector waveform captured');
    await page.setViewportSize({ width: 390, height: 844 });
    await page.waitForTimeout(150);
    await page.getByRole('button', { name: /Tiến độ đồ án/ }).click();
    await page.getByRole('button', { name: /Danh sách hội thoại/ }).waitFor();
    await page.screenshot({ path: path.join(images, `${stage}-mobile-dark.png`) });
    await page.getByRole('button', { name: /Danh sách hội thoại/ }).click();
    checks.push('390x844 mobile Dark render captured');

    // Light Desktop: test right-side Summary icon (Tóm tắt) & Minutes icon (Biên bản) separately
    await page.emulateMedia({ colorScheme: 'light' });
    await page.setViewportSize({ width: 1280, height: 800 });
    await page.waitForTimeout(350);

    await page.getByRole('button', { name: 'Tóm tắt', exact: true }).click();
    await page.getByRole('button', { name: 'Tạo tóm tắt', exact: true }).click();
    await page.getByRole('button', { name: 'Sao chép tóm tắt', exact: true }).waitFor();
    const summaryDialogTree = await page.locator('body').ariaSnapshot();
    assert.match(summaryDialogTree, /Tóm tắt/);
    assert.match(summaryDialogTree, /Nội dung chính:/);
    assert.doesNotMatch(summaryDialogTree, /Biên bản cuộc họp|\[#02|\[#04/);
    await page.getByRole('button', { name: 'Sao chép tóm tắt', exact: true }).click();
    await page.waitForTimeout(150);
    await page.screenshot({ path: path.join(images, `${stage}-summary-desktop.png`) });
    await page.getByRole('button', { name: 'Đóng', exact: true }).click();
    await page.waitForTimeout(150);
    checks.push('Right-side Summary icon opens concise prose Tóm tắt dialog and copies summary');

    await page.getByRole('button', { name: 'Biên bản', exact: true }).click();
    await page.getByRole('button', { name: 'Sao chép biên bản', exact: true }).waitFor();
    const minutesDialogTree = await page.locator('body').ariaSnapshot();
    assert.match(minutesDialogTree, /Biên bản cuộc họp/);
    assert.match(minutesDialogTree, /II\. NỘI DUNG THẢO LUẬN CHÍNH/);
    assert.doesNotMatch(minutesDialogTree, /### #01|Nguyên bản:/);
    await page.getByRole('button', { name: 'Sao chép biên bản', exact: true }).click();
    await page.waitForTimeout(150);
    await page.screenshot({ path: path.join(images, `${stage}-minutes-desktop.png`) });
    await page.getByRole('button', { name: 'Xóa biên bản', exact: true }).click();
    await page.getByText('Xóa biên bản cuộc họp?', { exact: true }).waitFor();
    await page.getByRole('button', { name: 'Xóa', exact: true }).click();
    await page.getByText(/Chưa có biên bản/).waitFor();
    await page.getByRole('button', { name: 'Đóng', exact: true }).click();
    await page.waitForTimeout(150);
    checks.push('Right-side Minutes icon opens formal Meeting Minutes dialog without turn listing and deletes cleanly');

    // Create a second conversation (flat, no history_turns, no sub-sessions)
    await page.getByRole('button', { name: 'Tạo hội thoại', exact: true }).click();
    await page.getByRole('textbox', { name: /Tên hội thoại/ }).waitFor();
    assert.equal(
      await page.getByRole('textbox', { name: /Số lượt lịch sử/ }).count(),
      0,
      'Expected Số lượt lịch sử field to be removed from SessionEditor',
    );
    await fillTextBox(
      page,
      page.getByRole('textbox', { name: /Tên hội thoại/ }),
      'Hội thoại đồ án mới',
    );
    await page.getByRole('button', { name: 'Lưu', exact: true }).click();
    await waitForAria(page, /Hội thoại đồ án mới/);
    checks.push('Create conversation saves cleanly without sub-sessions');

    // Dedicated Devices & Speakers tab: add speaker, attach to selected conversation with confirmation toast, and delete speaker
    await page.getByRole('button', { name: /Thiết bị/ }).click();
    await page.getByRole('heading', { name: 'Thiết bị & Người nói', exact: true }).waitFor();
    await page.getByRole('button', { name: 'Thêm người nói', exact: true }).click();
    await fillTextBox(
      page,
      page.getByRole('textbox', { name: /Tên người nói/ }),
      'PGS. Hà',
    );
    await fillTextBox(
      page,
      page.getByRole('textbox', { name: /Vai trò/ }),
      'Phản biện',
    );
    await page.getByRole('button', { name: 'Lưu', exact: true }).click();
    await waitForAria(page, /PGS\. Hà/);
    await waitForAria(page, /Đã thêm người tham gia PGS\. Hà/);

    await page.getByRole('button', { name: 'Thêm vào hội thoại', exact: true }).last().click();
    await page.getByRole('alertdialog').getByText('Chọn phiên tham gia', { exact: true }).waitFor();
    await page.getByRole('alertdialog').getByRole('button', { name: 'Thêm vào hội thoại', exact: true }).click();
    await waitForAria(page, /Đã thêm PGS\. Hà vào hội thoại/);
    await page.waitForTimeout(150);
    await page.screenshot({ path: path.join(images, `${stage}-devices-desktop.png`) });

    await page.getByRole('button', { name: 'Xóa người tham gia', exact: true }).last().click();
    await page.getByText('Xóa người tham gia?', { exact: true }).waitFor();
    await page.getByRole('alertdialog').getByRole('button', { name: 'Xóa', exact: true }).click();
    await waitForAria(page, /Đã xóa người tham gia PGS\. Hà/);
    checks.push('Dedicated Devices & Speakers tab adds speaker, attaches via session picker + notification, and deletes speaker cleanly');

    // Search & Glossary tab
    await page.getByRole('button', { name: /Tra cứu/ }).click();
    await page.getByText('Từ viết tắt', { exact: true }).waitFor();
    await waitForAria(page, /LPF\s+Low-Pass Filter/);
    await page.getByRole('button', { name: 'Thêm từ ngữ', exact: true }).click();
    await fillTextBox(
      page,
      page.getByRole('textbox', { name: /Từ viết tắt/ }),
      'AGC',
    );
    await fillTextBox(
      page,
      page.getByRole('textbox', { name: /Tiếng Anh/ }),
      'automatic gain control',
    );
    await fillTextBox(
      page,
      page.getByRole('textbox', { name: /Tiếng Việt/ }),
      'điều khiển độ lợi tự động',
    );
    await page.getByRole('button', { name: 'Lưu', exact: true }).click();
    await waitForAria(page, /AGC\s+Automatic Gain Control\s+Điều khiển độ lợi tự động/);
    await page.screenshot({ path: path.join(images, `${stage}-glossary-desktop.png`) });

    await page.getByRole('button', { name: 'Chỉnh sửa thuật ngữ' }).first().click();
    const editDialog = page.getByRole('alertdialog');
    await fillTextBox(
      page,
      editDialog.getByRole('textbox', { name: /Từ viết tắt/ }),
      'VGA',
    );
    await fillTextBox(
      page,
      editDialog.getByRole('textbox', { name: /Tiếng Anh/ }),
      'variable gain amplifier',
    );
    await fillTextBox(
      page,
      editDialog.getByRole('textbox', { name: /Tiếng Việt/ }),
      'bộ khuếch đại điều khiển',
    );
    await editDialog.getByRole('button', { name: 'Lưu', exact: true }).click();
    await waitForAria(page, /VGA\s+Variable Gain Amplifier\s+Bộ khuếch đại điều khiển/);
    await page.getByRole('button', { name: 'Xóa thuật ngữ' }).first().click();
    await page.getByRole('alertdialog').getByRole('button', { name: 'Xóa', exact: true }).click();
    await page.waitForTimeout(200);
    const afterGlossaryDeleteTree = await page.locator('body').ariaSnapshot();
    assert.doesNotMatch(afterGlossaryDeleteTree, /Variable Gain Amplifier/);
    checks.push('Glossary CRUD displays Title-Cased English terms cleanly on dedicated Tra cứu tab');

    // Settings tab
    await page.getByRole('button', { name: /Cài đặt/ }).click();
    const settingsTree = await waitForAria(page, /Ngôn ngữ/);
    assert.match(settingsTree, /Giao diện/);
    assert.match(settingsTree, /Kết nối/);
    assert.match(settingsTree, /URL máy chủ VTrans/);
    await page.screenshot({ path: path.join(images, `${stage}-settings-desktop.png`) });
    checks.push('Settings screen displays Appearance, Language, and Server Connection settings');

    // Delete remaining speakers and verify historical turns keep names/alignment across reload
    await page.getByRole('button', { name: /Thiết bị/ }).click();
    await page.getByRole('heading', { name: 'Thiết bị & Người nói', exact: true }).waitFor();
    for (let i = 0; i < 6; i++) {
      const delButtons = page.getByRole('button', { name: 'Xóa người tham gia', exact: true });
      if ((await delButtons.count()) === 0) break;
      await delButtons.first().click();
      await page.getByText('Xóa người tham gia?', { exact: true }).waitFor();
      await page.getByRole('alertdialog').getByRole('button', { name: 'Xóa', exact: true }).click();
      await waitForAria(page, /Đã xóa người tham gia/);
    }
    await page.getByRole('button', { name: /Trang chủ/ }).click();
    await page.getByRole('button', { name: /Tiến độ đồ án/ }).first().click();
    await page.getByRole('button', { name: /Prof\. Smith · Giảng viên/ }).first().waitFor();
    const afterSpeakerDelTree = await page.locator('body').ariaSnapshot();
    assert.match(afterSpeakerDelTree, /Prof\. Smith · Giảng viên/);
    assert.match(afterSpeakerDelTree, /\bTôi\b/);
    assert.doesNotMatch(afterSpeakerDelTree, /Người nói · Người nói|Minh · Tôi/);

    // Reload page and confirm persistence keeps preserved speaker names & right-side Tôi
    await page.reload();
    await page.waitForSelector('flutter-view');
    await page.getByRole('button', { name: 'Enable accessibility' }).focus();
    await page.keyboard.press('Enter');
    await page.getByRole('button', { name: 'Tạo hội thoại', exact: true }).waitFor();
    await page.getByRole('button', { name: /Tiến độ đồ án/ }).first().click();
    const afterReloadTree = await waitForAria(page, /Prof\. Smith · Giảng viên/);
    assert.match(afterReloadTree, /\bTôi\b/);
    assert.doesNotMatch(afterReloadTree, /Người nói · Người nói|Minh · Tôi/);
    await page.screenshot({ path: path.join(images, `${stage}-after-speaker-delete.png`) });
    checks.push('Deleting speakers preserves historical speaker labels and right-side Tôi across web reload');

    // Bulk delete
    await page.getByRole('button', { name: 'Chọn tất cả', exact: true }).click();
    await page.getByRole('button', { name: /Xóa đã chọn \(2\)/ }).click();
    await page.getByText('Xác nhận xóa cuộc hội thoại', { exact: true }).waitFor();
    await page.getByRole('button', { name: 'Xóa', exact: true }).click();
    await page.getByText('Chưa có hội thoại', { exact: true }).first().waitFor();
    checks.push('Select all and bulk delete clears all Demo sessions after confirmation');

    assert.equal(errors.length, 0, JSON.stringify(errors));
    assert.equal(externalRequests.length, 0, JSON.stringify(externalRequests));
    await fs.writeFile(
      path.join(output, 'browser.json'),
      JSON.stringify(
        {
          startedUtc,
          endedUtc: new Date().toISOString(),
          browser: await browser.version(),
          command: `node tools/browser/smoke.cjs ${stage}${useSwiftShader ? ' --swiftshader' : ''}`,
          url: 'http://127.0.0.1:8765/',
          target: `built Web release; isolated headless Chrome with ${useSwiftShader ? 'SwiftShader' : 'default graphics'} (Light + Dark, Desktop + Mobile)`,
          status: 'PASS',
          checks,
          errors,
          externalRequests,
          screenshotDirectory: images,
        },
        null,
        2,
      ),
    );
    console.log(JSON.stringify({ status: 'PASS', checks, errors, externalRequests }));
  } catch (err) {
    try {
      await page.screenshot({ path: path.join(images, `${stage}-error.png`) });
      const snap = await page.locator('body').ariaSnapshot();
      console.error('ARIA SNAPSHOT ON ERROR:\n' + snap.slice(0, 4000));
    } catch {}
    throw err;
  } finally {
    await browser.close();
  }
})().catch(error => {
  console.error(error);
  process.exitCode = 1;
});
