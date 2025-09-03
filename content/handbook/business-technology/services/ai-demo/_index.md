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
    
    // Use simple placeholder that CI/CD will replace
    const API_KEY = "ANTHROPIC_API_KEY_PLACEHOLDER";
    
    // Check if replacement happened
    if (API_KEY === "ANTHROPIC_API_KEY_PLACEHOLDER" || !API_KEY || API_KEY.length < 20) {
      answerDiv.innerHTML = `API key not configured properly<br>
        <small>Current value: "${API_KEY}"</small><br>
        <small>Please check GitLab CI/CD environment variables</small>`;
      return;
    }
    
    answerDiv.innerHTML = "Thinking...";

    try {
      const response = await fetch("https://api.anthropic.com/v1/messages", {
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

      if (!response.ok) {
        const errorText = await response.text();
        console.error("API Error:", errorText);
        
        if (response.status === 401) {
          answerDiv.innerHTML = "Invalid API key";
        } else if (response.status === 429) {
          answerDiv.innerHTML = "Rate limit exceeded. Please try again later.";
        } else {
          answerDiv.innerHTML = `API Error: ${response.status}`;
        }
        return;
      }

      const data = await response.json();
      
      if (data.content && data.content[0] && data.content[0].text) {
        answerDiv.innerHTML = `<div style='background:#f8f9fa;padding:15px;border-left:4px solid #007bff;border-radius:4px;'>
          <strong>💡 Answer:</strong><br><br>
          ${data.content[0].text.replace(/\n/g, '<br>')}
        </div>`;
      } else {
        answerDiv.innerHTML = "Unexpected response format from API";
        console.error("Unexpected response:", data);
      }

    } catch (error) {
      console.error("Network Error:", error);
      answerDiv.innerHTML = `Network Error: ${error.message}<br>
        <small>Check your internet connection and try again</small>`;
    }
  }

  // Allow Enter key to submit
  document.addEventListener('DOMContentLoaded', function() {
    document.getElementById('query').addEventListener('keypress', function(e) {
      if (e.key === 'Enter') {
        askClaude();
      }
    });
  });
</script>
