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
    
    if (!query.trim()) {
      answerDiv.innerHTML = "Please enter a question";
      return;
    }
    
    // Try multiple possible values the environment variable might have
    let API_KEY = "${ANTHROPIC_API_KEY}";
    
    // Debug: Show what we got
    console.log("Raw API_KEY:", API_KEY);
    console.log("API_KEY length:", API_KEY.length);
    
    // Check if replacement happened
    if (API_KEY === "${ANTHROPIC_API_KEY}" || !API_KEY || API_KEY.length < 10) {
      answerDiv.innerHTML = `API key not configured properly<br>
        Current value: "${API_KEY}"<br>
        Length: ${API_KEY.length}<br>
        <small>Check GitLab CI/CD logs and environment variables</small>`;
      return;
    }
    
    answerDiv.innerHTML = "Thinking...";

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

      console.log("Response status:", res.status);

      if (!res.ok) {
        const errorText = await res.text();
        throw new Error(`API request failed: ${res.status} - ${errorText}`);
      }

      const data = await res.json();
      answerDiv.innerHTML = "<b>💡 Answer:</b><br>" + data.content[0].text;
    } catch (err) {
      console.error("Error:", err);
      answerDiv.innerHTML = "Error: " + err.message;
    }
  }
</script>
