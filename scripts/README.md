# Scripts

Helper scripts for role development.

## install-git-hooks.sh

Installs git hooks for automatic pre-commit validation.

### Usage

```bash
./scripts/install-git-hooks.sh
```

### What it does

- Installs a pre-commit hook that runs `ansible-lint` on staged files
- Prevents commits when linting errors are found
- Only checks `.yml` and `.yaml` files (excluding molecule/ and .github/)

### Requirements

- ansible-lint must be installed:
  ```bash
  pip install ansible-lint
  ```

### Bypassing the hook

If you need to commit without validation (not recommended):

```bash
git commit --no-verify
```
