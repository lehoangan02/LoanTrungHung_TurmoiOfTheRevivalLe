# Loạn Trung Hưng

## Git

Work only on `main`. No branches, no worktrees. Commit or push only when asked.

## Sound

Keep every test run silent unless the work is about sound. An does not want sudden explosions. `love . test` and
`love . shot` are already muted; never add `--sound` to them, or run `love . play`, for any other work.

## Two sets of documents

| Set | Reader | Holds |
| --- | --- | --- |
| `Documents/` | People | Ideas, design, story and background. Plain language, no code, file paths or work logs |
| `AgentDocs/` | Agents | Status, implementation notes, guides, skills, hardware, anything else |

Keep them consistent at all times:

- Each fact lives in one place. `AgentDocs/` links to `Documents/` and never restates it.
- A change to the game, the design or the story updates both sets in the same piece of work.
- If they disagree with each other or with the game, fix it, or ask when it is unclear which is right.
- Before finishing, run `python3 Tools/check_docs.py`.
