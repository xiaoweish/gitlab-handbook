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
  // This would be replaced during GitLab Pages build
  const API_KEY = "${ANTHROPIC_API_KEY}";
  
  async function askClaude() {
    const query = document.getElementById("query").value;
    const answerDiv = document.getElementById("answer");
    
    if (!query.trim()) {
      answerDiv.innerHTML = "❌ Please enter a question";
      return;
    }
    
    if (!API_KEY || API_KEY === "${ANTHROPIC_API_KEY}") {
      answerDiv.innerHTML = "❌ API key not configured";
      return;
    }
    
    answerDiv.innerHTML = "⏳ Thinking...";

    try {
      const res = await fetch("https://api.anthropic.com/v1/messages", {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "x-api-key": API_KEY,
          "anthropic-version": "2023-06-01"
        },
        body: JSON.stringify({
          model: "claude-3-5-sonnet-20240620",
          max_tokens: 300,
          messages: [{ role: "user", content: query }]
        })
      });

      if (!res.ok) {
        throw new Error(`API request failed: ${res.status}`);
      }

      const data = await res.json();
      answerDiv.innerHTML = "<b>💡 Answer:</b><br>" + data.content[0].text;
    } catch (err) {
      console.error("Error:", err);
      answerDiv.innerHTML = "❌ Error: " + err.message;
    }
  }
</script>
