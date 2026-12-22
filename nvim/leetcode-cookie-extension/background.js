async function copyToClipboard(text) {
  if (!(await chrome.offscreen.hasDocument())) {
    await chrome.offscreen.createDocument({
      url: "offscreen.html",
      reasons: ["CLIPBOARD"],
      justification: "Copy the LeetCode cookie to the clipboard",
    });
  }
  await chrome.runtime.sendMessage({ target: "offscreen", text });
}

async function flash(ok) {
  await chrome.action.setBadgeBackgroundColor({ color: ok ? "#2e7d32" : "#c62828" });
  await chrome.action.setBadgeText({ text: ok ? "OK" : "X" });
  setTimeout(() => chrome.action.setBadgeText({ text: "" }), 2500);
}

chrome.action.onClicked.addListener(async () => {
  const cookies = await chrome.cookies.getAll({ domain: "leetcode.com" });
  const value = (name) => (cookies.find((c) => c.name === name) || {}).value;
  const csrf = value("csrftoken");
  const session = value("LEETCODE_SESSION");
  if (!csrf || !session) {
    await flash(false);
    return;
  }
  await copyToClipboard(`csrftoken=${csrf}; LEETCODE_SESSION=${session}`);
  await flash(true);
});
