---
title: "AI Demo"
description: "Q&A tool grounded on the GitLab handbook"
---

## GitLab Handbook Q&A (Local Assistant)

<div id="ai-demo" style="max-width: 800px;">
  <div style="margin-bottom: 15px;">
    <label for="localPort" style="display: block; margin-bottom: 5px; font-weight: bold;">Local Assistant Port:</label>
    <input type="number" id="localPort" value="8000" style="width:100px;padding:8px;border:1px solid #ddd;border-radius:4px;" />
    <small style="color:#666;margin-left:10px;">Default: 8000</small>
    <button onclick="checkConnection()" style="padding:5px 10px;margin-left:10px;background:#28a745;color:white;border:none;border-radius:4px;cursor:pointer;">Test Connection</button>
  </div>
  
  <div style="margin-bottom: 15px;">
    <label for="query" style="display: block; margin-bottom: 5px; font-weight: bold;">Question:</label>
    <textarea id="query" placeholder="Ask something about the GitLab handbook..." style="width:100%;height:80px;padding:10px;border:1px solid #ddd;border-radius:4px;"></textarea>
    <button onclick="askLocalAssistant()" style="padding:10px 20px;background:#007bff;color:white;border:none;border-radius:4px;margin-top:10px;cursor:pointer;">Ask Assistant</button>
  </div>
  
  <div id="status" style="margin-bottom: 10px;"></div>
  <div id="answer" style="margin-top:20px;"></div>
</div>

<script>
// Handle mixed content security warnings
function showMixedContentWarning() {
  const answerDiv = document.getElementById("answer");
  answerDiv.innerHTML = `<div style='background:#fff3cd;padding:20px;border:1px solid #ffeaa7;border-radius:4px;'>
    <strong>🔒 Security Issue: Mixed Content</strong><br><br>
    <p>You're accessing this page via HTTPS but trying to connect to HTTP localhost, which browsers block for security.</p>
    
    <p><strong>Solutions:</strong></p>
    <ol>
      <li><strong>Use HTTP version of handbook:</strong><br>
         Try accessing: <code>http://handbook.gitlab.com/...</code> (if available)
      </li>
      <li><strong>Use HTTPS for your local app:</strong><br>
         <div style="background:#f8f9fa;padding:10px;border-radius:4px;margin:10px 0;"><code>pip install pyopenssl<br><br># Then modify your app.py:<br>app.run(debug=True, host='0.0.0.0', port=8000, ssl_context='adhoc')</code></div>
         Then use: <code>https://localhost:8000</code>
      </li>
      <li><strong>Allow insecure content:</strong><br>
         Click the shield icon 🛡️ in your browser address bar → "Load unsafe scripts"
      </li>
    </ol>
  </div>`;
}

// Test connection to local assistant
async function checkConnection() {
  const port = document.getElementById("localPort").value || "8000";
  const statusDiv = document.getElementById("status");
  
  statusDiv.innerHTML = '<div style="color: #0c5460; padding: 8px; background: #d1ecf1; border: 1px solid #bee5eb; border-radius: 4px;">🔍 Testing connection...</div>';
  
  try {
    const response = await fetch(`http://localhost:${port}/api/health`);
    const data = await response.json();
    
    statusDiv.innerHTML = '<div style="color: #155724; padding: 8px; background: #d4edda; border: 1px solid #c3e6cb; border-radius: 4px;">✅ ' + data.message + '</div>';
  } catch (error) {
    console.error('Connection error:', error);
    
    // Check if it's a mixed content issue
    if (window.location.protocol === 'https:' && error.message.includes('Failed to fetch')) {
      statusDiv.innerHTML = '<div style="color: #856404; padding: 8px; background: #fff3cd; border: 1px solid #ffeaa7; border-radius: 4px;">⚠️ HTTPS→HTTP blocked by browser security</div>';
      showMixedContentWarning();
    } else {
      statusDiv.innerHTML = '<div style="color: #721c24; padding: 8px; background: #f8d7da; border: 1px solid #f5c6cb; border-radius: 4px;">❌ Cannot connect. Make sure your local assistant is running.</div>';
    }
  }
}

// Send question to local assistant
async function askLocalAssistant() {
  const query = document.getElementById("query").value;
  const port = document.getElementById("localPort").value || "8000";
  const answerDiv = document.getElementById("answer");
  const statusDiv = document.getElementById("status");
  
  if (!query.trim()) {
    answerDiv.innerHTML = '<div style="color: #dc3545; padding: 10px; background: #f8d7da; border: 1px solid #f5c6cb; border-radius: 4px;">❌ Please enter a question</div>';
    return;
  }
  
  statusDiv.innerHTML = '<div style="color: #0c5460; padding: 8px; background: #d1ecf1; border: 1px solid #bee5eb; border-radius: 4px;">🤖 Assistant is thinking...</div>';
  answerDiv.innerHTML = "";
  
  try {
    const response = await fetch(`http://localhost:${port}/api/ask`, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        question: query
      })
    });
    
    if (!response.ok) {
      throw new Error(`HTTP ${response.status}: ${response.statusText}`);
    }
    
    const data = await response.json();
    
    statusDiv.innerHTML = '<div style="color: #155724; padding: 8px; background: #d4edda; border: 1px solid #c3e6cb; border-radius: 4px;">✅ Answer received from local assistant</div>';
    
    // Show answer with sources
    let sourcesHtml = '';
    if (data.sources && data.sources.length > 0) {
      sourcesHtml = '<div style="margin-top: 15px; padding: 10px; background: #f8f9fa; border-radius: 4px;"><strong>📚 Sources:</strong><ul style="margin: 5px 0; padding-left: 20px;">';
      data.sources.forEach(source => {
        sourcesHtml += `<li><strong>${source.title}</strong> (${source.path}) - Score: ${source.score.toFixed(3)}</li>`;
      });
      sourcesHtml += '</ul></div>';
    }
    
    answerDiv.innerHTML = `<div style='background:#d4edda;padding:20px;border:1px solid #c3e6cb;border-radius:4px;'>
      <strong>🤖 Local Assistant Answer:</strong><br><br>
      <div style="line-height: 1.6; white-space: pre-wrap;">${data.answer}</div>
      ${sourcesHtml}
    </div>`;
    
  } catch (error) {
    console.error('Error:', error);
    
    if (window.location.protocol === 'https:' && error.message.includes('Failed to fetch')) {
      statusDiv.innerHTML = '<div style="color: #856404; padding: 8px; background: #fff3cd; border: 1px solid #ffeaa7; border-radius: 4px;">⚠️ HTTPS→HTTP blocked by browser</div>';
      showMixedContentWarning();
    } else {
      statusDiv.innerHTML = '<div style="color: #721c24; padding: 8px; background: #f8d7da; border: 1px solid #f5c6cb; border-radius: 4px;">❌ Connection failed</div>';
      
      answerDiv.innerHTML = `<div style='background:#fff3cd;padding:15px;border:1px solid #ffeaa7;border-radius:4px;'>
        <strong>⚠️ Connection Failed</strong><br><br>
        <p><strong>Error:</strong> ${error.message}</p>
      </div>`;
    }
  }
}

// Initialize page functionality
document.addEventListener('DOMContentLoaded', function() {
  // Auto-test connection on page load
  setTimeout(checkConnection, 500);
  
  // Add keyboard support - Ctrl+Enter to ask question
  document.getElementById('query').addEventListener('keypress', function(e) {
    if (e.key === 'Enter' && e.ctrlKey) {
      askLocalAssistant();
    }
  });
  
  // Add Enter key support for port field
  document.getElementById('localPort').addEventListener('keypress', function(e) {
    if (e.key === 'Enter') {
      checkConnection();
    }
  });
});
</script>
