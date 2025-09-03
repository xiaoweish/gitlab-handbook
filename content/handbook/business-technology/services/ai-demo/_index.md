---
title: "AI Demo"
description: "Q&A tool grounded on the GitLab handbook"
---

## GitLab Handbook Q&A (Direct Claude Demo)

Try asking a question below:

<div id="ai-demo" style="max-width: 800px;">
  <div style="margin-bottom: 15px;">
    <label for="apikey" style="display: block; margin-bottom: 5px; font-weight: bold;">API Key:</label>
    <input type="password" id="apikey" placeholder="Enter your Anthropic API key (starts with sk-ant-api03-)" style="width:100%;padding:10px;border:1px solid #ddd;border-radius:4px;" />
    <small style="display:block;color:#666;margin-top:5px;">
      Get your API key from <a href="https://console.anthropic.com/" target="_blank" style="color:#007bff;">console.anthropic.com</a>
      • Your key stays in your browser and is never stored
    </small>
  </div>
  
  <div style="margin-bottom: 15px;">
    <label for="query" style="display: block; margin-bottom: 5px; font-weight: bold;">Question:</label>
    <input type="text" id="query" placeholder="Ask something about the GitLab handbook..." style="width:70%;padding:10px;border:1px solid #ddd;border-radius:4px;" />
    <button onclick="askClaude()" style="padding:10px 20px;background:#007bff;color:white;border:none;border-radius:4px;margin-left:10px;cursor:pointer;">Ask</button>
  </div>
  
  <div id="answer" style="margin-top:20px;"></div>
</div>

<script>
  async function askClaude() {
    const query = document.getElementById("query").value;
    const apiKey = document.getElementById("apikey").value;
    const answerDiv = document.getElementById("answer");
    
    // Clear previous results
    answerDiv.innerHTML = "";
    
    if (!query.trim()) {
      answerDiv.innerHTML = '<div style="color: #dc3545; padding: 10px; background: #f8d7da; border: 1px solid #f5c6cb; border-radius: 4px;">❌ Please enter a question</div>';
      return;
    }
    
    if (!apiKey.trim()) {
      answerDiv.innerHTML = '<div style="color: #dc3545; padding: 10px; background: #f8d7da; border: 1px solid #f5c6cb; border-radius: 4px;">❌ Please enter your API key</div>';
      return;
    }
    
    if (!apiKey.startsWith('sk-ant-api03-')) {
      answerDiv.innerHTML = '<div style="color: #dc3545; padding: 10px; background: #f8d7da; border: 1px solid #f5c6cb; border-radius: 4px;">❌ Invalid API key format. Should start with "sk-ant-api03-"</div>';
      return;
    }
    
    answerDiv.innerHTML = '<div style="color: #0c5460; padding: 10px; background: #d1ecf1; border: 1px solid #bee5eb; border-radius: 4px;">⏳ Thinking...</div>';

    try {
      // Use CORS proxy to bypass CORS restrictions
      const proxyUrl = 'https://cors-anywhere.herokuapp.com/';
      const targetUrl = 'https://api.anthropic.com/v1/messages';
      
      const response = await fetch(proxyUrl + targetUrl, {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "x-api-key": apiKey,
          "anthropic-version": "2023-06-01",
          "X-Requested-With": "XMLHttpRequest"
        },
        body: JSON.stringify({
          model: "claude-3-5-sonnet-20240620",
          max_tokens: 300,
          messages: [{ role: "user", content: query }]
        })
      });

      if (!response.ok) {
        let errorMessage = `HTTP ${response.status}`;
        
        if (response.status === 401) {
          errorMessage = "Invalid API key";
        } else if (response.status === 429) {
          errorMessage = "Rate limit exceeded. Please try again later.";
        } else if (response.status === 400) {
          errorMessage = "Bad request - please check your input";
        } else if (response.status === 403) {
          errorMessage = "CORS proxy access denied. Try requesting access at cors-anywhere.herokuapp.com/corsdemo";
        }
        
        answerDiv.innerHTML = `<div style="color: #dc3545; padding: 10px; background: #f8d7da; border: 1px solid #f5c6cb; border-radius: 4px;">❌ Error: ${errorMessage}</div>`;
        return;
      }

      const data = await response.json();
      
      if (data.content && data.content[0] && data.content[0].text) {
        answerDiv.innerHTML = `<div style='background:#d4edda;padding:15px;border:1px solid #c3e6cb;border-radius:4px;'>
          <strong>💡 Answer:</strong><br><br>
          <div style="line-height: 1.5;">${data.content[0].text.replace(/\n/g, '<br>')}</div>
        </div>`;
      } else {
        answerDiv.innerHTML = '<div style="color: #dc3545; padding: 10px; background: #f8d7da; border: 1px solid #f5c6cb; border-radius: 4px;">❌ Unexpected response format from API</div>';
        console.error("Unexpected response:", data);
      }

    } catch (error) {
      console.error("Network Error:", error);
      
      let errorMessage = error.message;
      if (error.message.includes("cors-anywhere")) {
        errorMessage = "CORS proxy error. Please visit cors-anywhere.herokuapp.com/corsdemo to request temporary access, then try again.";
      }
      
      answerDiv.innerHTML = `<div style="color: #dc3545; padding: 10px; background: #f8d7da; border: 1px solid #f5c6cb; border-radius: 4px;">❌ Network Error: ${errorMessage}</div>`;
    }
  }

  // Allow Enter key to submit from either input field
  document.addEventListener('DOMContentLoaded', function() {
    const queryInput = document.getElementById('query');
    const apiKeyInput = document.getElementById('apikey');
    
    if (queryInput) {
      queryInput.addEventListener('keypress', function(e) {
        if (e.key === 'Enter') {
          askClaude();
        }
      });
    }
    
    if (apiKeyInput) {
      apiKeyInput.addEventListener('keypress', function(e) {
        if (e.key === 'Enter') {
          askClaude();
        }
      });
    }
  });
</script>
