// n8n Code node · W3 Brain agent · "Tidy answer"
// Mode: Run Once for Each Item
// The system prompt tells Claude to reply "[NO_ANSWER] department=<dept>"
// when memory and data have nothing. We turn that into flags the callers use.
// Slack bolds with *one* asterisk, so **text** from the model becomes *text*.
const raw = String($json.output || '').trim().replace(/\*\*(.+?)\*\*/g, '*$1*');
const m = raw.match(/\[NO_ANSWER\]\s*department\s*=\s*([a-z]+)/i);
return {
  json: {
    answer: m ? '' : raw,
    no_answer: !!m,
    department: m ? m[1].toLowerCase() : null,
  },
};
