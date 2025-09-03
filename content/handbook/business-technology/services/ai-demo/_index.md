---
title: "AI Demo"
description: "Q&A tool grounded on the GitLab handbook"
---

## GitLab Handbook Q&A (Local Assistant)

<div id="ai-demo">
  <div class="form-group">
    <label for="localPort">Local Assistant Port:</label>
    <input type="number" id="localPort" value="8000" />
    <small>Default: 8000</small>
    <button onclick="checkConnection()" class="btn btn-success">Test Connection</button>
  </div>

  <div class="form-group">
    <label for="query">Question:</label>
    <textarea id="query" placeholder="Ask something about the GitLab handbook..."></textarea>
    <button onclick="askLocalAssistant()" class="btn btn-primary">Ask Assistant</button>
  </div>

  <div id="status"></div>
  <div id="answer"></div>
</div>

<style>
  #ai-demo {
    max-width: 800px;
    font-family: sans-serif;
  }
  .form-group {
    margin-bottom: 15px;
  }
  label {
    display: block;
    margin-bottom: 5px;
    font-weight: bold;
  }
  input[type="number"], textarea {
    border: 1px solid #ddd;
    border-radius: 4px;
    padding: 8px;
    width: 100%;
    box-sizing: border-box;
  }
  input[type="number"] {
    width: 100px;
    display: inline-block;
  }
  small {
    color: #666;
    margin-left: 10px;
  }
  textarea {
    height: 80px;
    resize: vertical;
  }
  button {
    border: none;
    border-radius: 4px;
    cursor: pointer;
    margin-top: 10px;
    padding: 8px 15px;
  }
  .btn-success {
    background: #28a745;
    color: white;
    margin-left: 10px;
  }
  .btn-primary {
    background: #007bff;
    color: white;
  }
  #status, #answer {
    margin-top: 15px;
  }
</style>

<script>
  function showMixedContentWarning() {
    const answerDiv = document.getElementById("answer");
    answerDiv.innerHTML = `
      <div style="background:#fff3cd;padding:20px;border:1px solid #ffeaa7;border-radius:4px;">
        <strong>🔒 Security Issue: Mixed Content</strong><br><br>
        <p>You're accessing this page via HTTPS but trying to connect to HTTP localhost, which browsers block for security.</p>
        <p><strong>Solutions:</strong></p>
        <ol>
          <li><strong>Use HTTP version of handbook:</strong><br>
             Try accessing: <code>http://handbook.gitlab.com/...</code>
          </li>
          <li><strong>Use HTTPS for your local app:</strong><br>
             <pre>pip install pyopenssl

# app.py
app.run(debug=True, host='0.0.0.0', port=8000, ssl_context='adhoc')</pre>
             Then open: <code>https://localhost:8000</code>
          </li>
          <li><strong>Allow insecure content:</strong><br>
             Click the 🛡️ shield icon in your browser → "Load unsafe scripts"
          </li>
        </ol>
      </div>`;
  }

  async function checkConnection() {
    const port = document.getElementById("localPort").value || "8000";
    const statusDiv = document.getElementById("status");
    statusDiv.innerHTML = '<div style="background:#d1ecf1;color:#0c5460;padding:8px;border:1px solid #bee5eb;border-radius:4px;">🔍 Testing connection...</div>';

    try {
      const response = await fetch(`http://localhost:${port}/api/health`);
      const data = await response.json();
      statusDiv.innerHTML = '<div style="background:#d4edda;color:#155724;padding:8px;border:1px solid #c3e6cb;border-radius:4px;">✅ ' + data.message + '</div>';
    } catch (error) {
      console.error('Connection error:', error);
      if (window.location.protocol === 'https:' && error.message.includes('Failed to fetch')) {
        statusDiv.innerHTML = '<div style="background:#fff3cd;color:#856404;padding:8px;border:1px solid #ffeaa7;border-radius:4px;">⚠️ HTTPS→HTTP blocked</div>';
        showMixedContentWarning();
      } else {
        statusDiv.innerHTML = '<div style="background:#f8d7da;color:#721c24;padding:8px;border:1px solid #f5c6cb;border-radius:4px;">❌ Cannot connect. Make sure your local assistant is running.</div>';
      }
    }
  }

  async function askLocalAssistant() {
    const query = document.getElementById("query").value;
    const port = document.getElementById("localPort").value || "8000";
    const answerDiv = document.getElementById("answer");
    const statusDiv = document.getElementById("status");

    if (!query.trim()) {
      answerDiv.innerHTML = '<div style="background:#f8d7da;color:#dc3545;padding:10px;border:1px solid #f5c6cb;border-radius:4px;">❌ Please enter a question</div>';
      return;
    }

    statusDiv.innerHTML = '<div style="background:#d1ecf1;color:#0c5460;padding:8px;border:1px solid #bee5eb;border-radius:4px;">🤖 Assistant is thinking...</div>';
    answerDiv.innerHTML = "";

    try {
      const response = await fetch(`http://localhost:${port}/api/ask`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ question: query })
      });

      if (!response.ok) throw new Error(`HTTP ${response.status}: ${response.statusText}`);
      const data = await response.json();

      statusDiv.innerHTML = '<div style="background:#d4edda;color:#155724;padding:8px;border:1px solid #c3e6cb;border-radius:4px;">✅ Answer received</div>';

      let sourcesHtml = '';
      if (data.sources?.length) {
        sourcesHtml = '<div style="margin-top:15px;padding:10px;background:#f8f9fa;border-radius:4px;"><strong>📚 Sources:</strong><ul style="margin:5px 0;padding-left:20px;">';
        data.sources.forEach(s => {
          sourcesHtml += `<li><strong>${s.title}</strong> (${s.path}) - Score: ${s.score.toFixed(3)}</li>`;
        });
        sourcesHtml += '</ul></div>';
      }

      answerDiv.innerHTML = `
        <div style="background:#d4edda;padding:20px;border:1px solid #c3e6cb;border-radius:4px;">
          <strong>🤖 Local Assistant Answer:</strong><br><br>
          <div style="line-height:1.6;white-space:pre-wrap;">${data.answer}</div>
          ${sourcesHtml}
        </div>`;
    } catch (error) {
      console.error('Error:', error);
      if (window.location.protocol === 'https:' && error.message.includes('Failed to fetch')) {
        statusDiv.innerHTML = '<div style="background:#fff3cd;color:#856404;padding:8px;border:1px solid #ffeaa7;border-radius:4px;">⚠️ HTTPS→HTTP blocked</div>';
        showMixedContentWarning();
      } else {
        statusDiv.innerHTML = '<div style="background:#f8d7da;color:#721c24;padding:8px;border:1px solid #f5c6cb;border-radius:4px;">❌ Connection failed</div>';
        answerDiv.innerHTML = `<div style="background:#fff3cd;padding:15px;border:1px solid #ffeaa7;border-radius:4px;">
          <strong>⚠️ Connection Failed</strong><br><br>
          <p><strong>Error:</strong> ${error.message}</p>
        </div>`;
      }
    }
  }

  document.addEventListener('DOMContentLoaded', () => {
    setTimeout(checkConnection, 500);
    document.getElementById('query').addEventListener('keypress', e => {
      if (e.key === 'Enter' && e.ctrlKey) askLocalAssistant();
    });
    document.getElementById('localPort').addEventListener('keypress', e => {
      if (e.key === 'Enter') checkConnection();
    });
  });
</script>
