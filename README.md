# Brookfield Council — WCAG Audit Demo Site

## File Structure

```
govfail/
├── index.html          Main site page
├── contact.html        Inaccessible contact form (separate page)
├── departments.html    Nav landing page
├── residents.html      Nav landing page
├── activities.html     Nav landing page
├── calendars.html      Nav landing page
├── government.html     Nav landing page
├── howdoi.html         Nav landing page
├── about.html          Nav landing page
├── media.html          Nav landing page (trap-close menu)
├── css/
│   ├── styles.css      Main page styles
│   └── form.css        Contact form styles
└── js/
    └── main.js         Navigation, carousel, drag-drop, social feed, back-to-top
```

---

## How to Upload to GitHub Pages (step by step)

### Step 1 — Create a GitHub account
If you don’t have one: https://github.com/join

### Step 2 — Create a new repository
1. Sign in to GitHub
2. Click the **+** icon (top right) → **New repository**
3. Repository name: `brookfield-council` (or any name)
4. Set to **Public**
5. Leave everything else as default
6. Click **Create repository**

### Step 3 — Upload all files
1. On your new repo page click **Add file → Upload files**
2. Open the `govfail` folder on your computer
3. Select ALL files and folders inside it:
   - All `.html` files
   - The `css/` folder
   - The `js/` folder
4. Drag them into the GitHub upload area (or click ‘choose your files’)
5. Write a commit message, e.g. `Add site files`
6. Click **Commit changes**

> ⚠️ `index.html` MUST be at the root of the repo — not inside a subfolder

### Step 4 — Enable GitHub Pages
1. In your repo, click the **Settings** tab
2. In the left sidebar click **Pages**
3. Under **Source** choose: **Deploy from a branch**
4. Branch: `main` — Folder: `/ (root)`
5. Click **Save**

### Step 5 — Get your URL
After 60–120 seconds your site will be live at:

```
https://YOUR-GITHUB-USERNAME.github.io/brookfield-council/
```

Contact form:
```
https://YOUR-GITHUB-USERNAME.github.io/brookfield-council/contact.html
```

---

## Intentional WCAG Failures

### index.html / styles.css / main.js

| Failure | WCAG Criterion |
|---|---|
| No skip link | 2.4.1 |
| Chevrons hover-only, tabindex=“-1” | 2.1.1 |
| No aria-expanded / aria-haspopup on nav | 4.1.2 |
| Bad ARIA: aria-label on <ul>, role misuse | 4.1.2 |
| Keyboard trap: Escape blocked, Tab wraps in submenus | 2.1.2 |
| “Media” submenu close sends focus to footer | 2.4.3 |
| Unpauseable background animation | 2.2.2, 2.3.3 |
| Heading order H1→H3→H5→H6→H2→H4→H3→H4→H2(empty)→H5 | 1.3.1 |
| Empty heading tag | 1.3.1 |
| Breadcrumbs: div not nav, no ol, slash in link, no aria-current | 1.3.1, 2.4.8 |
| Drag-and-drop only (no keyboard alternative) | 2.1.1 |
| Images: filename as alt text | 1.1.1 |
| Low-contrast text (multiple, 1.4:1 to 3.1:1) | 1.4.3 |
| Near-invisible focus indicator (1px dotted, 18% opacity) | 2.4.7 |
| Back to top: visual scroll only, focus not moved | 2.4.3 |

### contact.html / form.css

| Failure | WCAG Criterion |
|---|---|
| Page title is just “Form” | 2.4.2 |
| No skip link | 2.4.1 |
| No way back to main site | 2.4.1 |
| aria-hidden=”true” on entire <form> | 1.3.1, 4.1.2 |
| tabindex=”-1” on all inputs, radios, submit | 2.1.1 |
| No <label> elements — placeholder text only | 1.3.1, 3.3.2 |
| No autocomplete attributes | 1.3.5 |
| Radio buttons not in <fieldset>/<legend> | 1.3.1 |
| Only * shown — no explanation of required fields | 3.3.2 |
| Vague instructions throughout | 3.3.2 |
| Vague, low-contrast error messages not programmatically linked | 3.3.1, 1.4.3 |
| Submit: tabindex=”-1”, inside aria-hidden form | 4.1.2 |
| Heading order: H4 → H2 → H6(empty) → H3 → H5 → H3 | 1.3.1 |
| Headings with <br> tags inside them | 1.3.1 |
| Empty heading | 1.3.1 |
| Unpauseable background animation | 2.2.2, 2.3.3 |
| Near-invisible focus indicator | 2.4.7 |
| Low contrast throughout (1.4:1 to 2.9:1) | 1.4.3 |
