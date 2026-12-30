# Exercises for the vogella Git book

The `exercise` script creates a small practice repository for each exercise and checks your result.
It runs on Linux, macOS and Windows.
On Windows, use Git Bash, which comes with [Git for Windows](https://git-scm.com/downloads).

```console
git clone https://github.com/vogellacompany/git-book-exercises.git
cd git-book-exercises
./exercise start conflict
./exercise check conflict
```

`./exercise` without arguments lists all exercises.
The practice repositories are in the directory `git-exercises`.
To repeat an exercise, delete its directory and start it again.

`test.sh` solves all exercises and is used for the automatic tests.
