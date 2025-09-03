---
title: "AI Demo"
description: "Q&A tool grounded on the GitLab handbook"
---

## GitLab Handbook Q&A (Direct Claude Demo)

Try asking a question below:

<div id="ai-demo">
  <input type="text" id="query" placeholder="Ask something..." style="width:60%;padding:8px;" />
  <button onclick="askClaude()">Ask</button>
  <div id="answer" style="margin-top:20px;"></div>
</div>

<script>
  async function askClaude() {
    const query = document.getElementById("query").value;
    const answerDiv = document.getElementById("answer");
    answerDiv.innerHTML = "⏳ Thinking...";

    const apiKey = process.env.ANTHROPIC_API_KEY;
    if (!apiKey) {
      throw new Error("ANTHROPIC_API_KEY environment variable is not set");
    }

    try {
      const res = await fetch("https://api.anthropic.com/v1/messages", {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "x-api-key": apiKey
        },
        // ... rest of your code

      const data = await res.json();
      answerDiv.innerHTML = "<b>💡 Answer:</b><br>" + data.content[0].text;
    } catch (err) {
      answerDiv.innerHTML = "❌ Error: " + err;
    }
  }
</script>
