---
title: Trying it yourself
description: Before release, the reviewer uses a feature like a person would, then you get a link and tell the team what you see.
---

Tests don't tell you whether a feature feels right, or what happens when someone presses the button twice. So anything people can see or use gets tried before release: first by the reviewer, then by you if you want to.

## The reviewer goes first

On every change people can see or use, the reviewer runs the app and does what people do: presses things twice, goes back, reloads, cuts the connection, tries it with nothing in it and with far too much. What breaks goes back to the developer before you see it. Anything it couldn't try, such as a purchase on a real phone, is listed so you know.

## Then you

When a feature is ready to release, you're offered a try along with the release decision. If you use the [Owner board](/dev-team/board/testing/), the test is there with its steps. Say **skip** and that's the end of it. A small fix just comes with one line on how to check it.

If you say yes:

1. You get a link (or the one thing to open), signed in, with something to act on, and up to five things worth a person's eye.
2. Say what you notice as you go, in any order. Each gets a one-line reply.
3. Say you're done. You get one numbered list: what's being fixed now, what needs its own ticket, what's already known, and what's meant to work that way. Move anything you disagree with by its number.
4. Fixes show up in the same place, and it stays up until you're finished.

You can ask any time: "let me try the export".

## How it knows what to start

The first time, the reviewer works out how a person runs your project from its stack, scripts and skills, proves it works, and saves it in `standards/owner-testing.md` for next time. If your project already has a script or skill that starts a preview, it uses that.

| Your project | What you get |
|---|---|
| web app | a page, already signed in to a test account |
| phone app | a web build or simulator for the flow, a test build on your phone for touch, purchases and notifications |
| desktop app | a separate copy beside the one you use, with sample files |
| command line, library or API | commands to paste, and what should come back |
| anything that needs a second person | an agent plays the other side |

It never replaces the copy you use, and asks before anything that costs money or reaches a real person.

At the `autonomous` [level](/dev-team/autonomy/), the release doesn't wait for you: the offer comes with the finished report.

Don't want to be asked at all? Say so once, or set **Offer: off** in `standards/owner-testing.md`. Reviewers still use every change themselves, and you can ask to try something at any time.

Full rules: [workflow/owner-testing.md](https://github.com/J-T-McC/dev-team/blob/main/workflow/owner-testing.md).
