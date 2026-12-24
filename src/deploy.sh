#!/usr/bin/env bash

set -euo pipefail

BLOG_BRANCH="blog"
DEPLOY_BRANCH="main"
BUILD_DIR="public"
ORIGIN="github"

# Ensure we're in the repository root
REPO_ROOT="$(git rev-parse --show-toplevel)"
cd "$REPO_ROOT/src/"

CURRENT_BRANCH="$(git branch --show-current)"

echo "==> Starting deployment..."

# Ensure working tree is clean
if [[ -n "$(git status --porcelain)" ]]; then
  echo "Error: Working tree is not clean. Commit or stash your changes first."
  exit 1
fi

# Make sure we have the latest remote branches
git fetch "$ORIGIN"

# Switch to blog branch
echo "==> Switching to $BLOG_BRANCH..."
git checkout "$BLOG_BRANCH"
git pull --ff-only "$ORIGIN" "$BLOG_BRANCH"

# Build website
echo "==> Building website with Zola..."
zola build

if [[ ! -d "$BUILD_DIR" ]]; then
  echo "Error: Build directory '$BUILD_DIR' not found."
  exit 1
fi

# Copy generated website to a temporary directory
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

echo "copying to tmp dir $TMP_DIR/"
cp -a "$BUILD_DIR"/. "$TMP_DIR"/

# Switch to deployment branch
echo "==> Switching to $DEPLOY_BRANCH..."
git checkout "$DEPLOY_BRANCH"
git pull --ff-only "$ORIGIN" "$DEPLOY_BRANCH"

# Replace main branch contents with generated website
echo "==> Updating deployment branch..."
cd ..
find . -mindepth 1 -maxdepth 1 \
  ! -name '.git' \
  -exec rm -rf {} +
# git rm -rf .

cp -a "$TMP_DIR"/. .

# Commit and push
git add -A

if git diff --cached --quiet; then
  echo "==> No changes to deploy."
else
  git commit -m "Deploy website from $BLOG_BRANCH"
  git push "$ORIGIN" "$DEPLOY_BRANCH"
fi

# Return to original branch
echo "==> Returning to $BLOG_BRANCH..."
git checkout "$BLOG_BRANCH"

echo "==> Deployment complete!"
