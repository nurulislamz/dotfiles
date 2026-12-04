---
name: resume-grok
description: >
  Resume or continue work from an older Grok CLI session that the current
  session picker cannot open. Use when the user says "resume my old Grok
  session", "continue from before the update", or names an earlier Grok
  session by description, path, or session ID.
metadata:
  short-description: "Continue from an older Grok CLI session"
argument-hint: "[words describing the session | session id | latest]"
---

Set `TOOL=grok`. The directory containing this file is the skill directory;
resolve it if it is a symlink. Set `SHARED_DIR` to
`<skill directory>/../shared/resume-session`. Read and follow
`$SHARED_DIR/CORE.md`, using `$ARGUMENTS` unchanged as the optional session
reference.
