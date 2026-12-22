chrome.runtime.onMessage.addListener((message) => {
  if (message.target !== "offscreen") return;
  const field = document.getElementById("t");
  field.value = message.text;
  field.select();
  document.execCommand("copy");
  window.close();
});
