---
title: Trying it yourself
description: Before release, the reviewer uses a feature like a person would, then you get a link and tell the team what you see.
---

Tests don't show whether a feature feels right, so anything people can see or use gets tried before release. The reviewer tries it first. Then you can, if you want to.

## The reviewer goes first

On every change people can see or use, the reviewer runs the app the way a person would. That includes pressing things twice, going back, reloading, losing the connection, and using it with no data and with far too much. Anything that breaks goes back to the developer before you see it. You also get a list of what the reviewer couldn't try, such as a purchase on a real phone.

## When it's your turn

When a feature is ready to release, you're asked whether you want to try it before you approve the release. If you use the [Owner board](/dev-team/board/testing/), the test is there with its steps. If you say **skip**, you won't be asked again for that change. A small fix comes with one line on how to check it.

If you say yes:

1. You get a link, or the one thing to open, already signed in and with something to try it on. You also get up to five things to look at.
2. Say what you notice as you go, in any order. Each gets a one-line reply.
3. Say you're done. You get one numbered list: what's being fixed now, what needs its own ticket, what's already known, and what's meant to work that way. Move anything you disagree with by its number.
4. Fixes show up in the same place, and it stays up until you're finished.

You can ask any time: "let me try the export".

## How it knows what to start

The first time, the reviewer works out how a person runs your project from its stack, scripts and skills, checks that it works, and saves it in `standards/owner-testing.md` for next time. If your project already has a script or skill that starts a preview, it uses that.

| Your project | What you get |
|---|---|
| web app | a page, already signed in to a test account |
| phone app | a web build or simulator for the flow, a test build on your phone for touch, purchases and notifications |
| desktop app | a separate copy beside the one you use, with sample files |
| command line, library or API | commands to paste, and what should come back |
| anything that needs a second person | an agent plays the other side |

It never replaces the copy you use, and asks before anything that costs money or reaches a real person.

At the `autonomous` [level](/dev-team/autonomy/), the release doesn't wait for you. The offer comes with the finished report.

If you don't want to be asked at all, say so once or set **Offer: off** in `standards/owner-testing.md`. Reviewers still try every change themselves, and you can ask to try something at any time.

Full rules: [workflow/owner-testing.md](https://github.com/J-T-McC/dev-team/blob/main/workflow/owner-testing.md).
