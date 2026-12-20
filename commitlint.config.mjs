// The commit hook and CI both read this.
export default {
  extends: ["@commitlint/config-conventional"],
  // A fixup or merge commit would land on main as written, so none is let through.
  defaultIgnores: false,
  rules: {
    // Dependabot starts its subjects with a capital and writes long lines in its bodies.
    "subject-case": [0],
    "body-max-line-length": [0],
    "footer-max-line-length": [0],
  },
};
