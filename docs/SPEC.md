# Spec: Expense Splitter (Rails)

## Problem Statement

When friends share costs (a trip, a dinner, a shared flat), one person pays and others owe them. Keeping track of who paid what, who owes whom, and how to settle up is tedious and error-prone, especially in yen, where amounts can't be split into fractions and the leftover yen has to go to someone. Notes apps and spreadsheets don't show live balances to every member on their own device.

## Solution

A web app where users sign up, create a **group**, invite friends with a link, and record **expenses**. Each expense is split equally among the chosen members in whole yen, with a clear and predictable rule for leftover yen. The app shows each member's **balance** and a short list of suggested **transfers** to settle up, and lets members record a **settlement** when someone pays someone back. Everyone in the group sees the same data from their own device.

## Glossary

- **User**: a person with an account (email + password) and a display name.
- **Display name**: whatever a user wants friends to see ("Aki", "Yamada Taro", "Ben-chan"). Not a legal name, not unique.
- **Group**: a set of users sharing costs, e.g. "Okinawa trip".
- **Membership**: a user belonging to a group. Its creation time defines **join order**.
- **Expense**: money one member (the **payer**) spent for some members of the group (the **participants**).
- **Share**: the amount of one expense that one participant owes.
- **Balance**: a member's net position in a group. Positive means others owe them; negative means they owe others.
- **Settlement**: a recorded payment from one member to another to reduce what they owe.
- **Transfer suggestion**: a computed "X pays Y ¥N" step that settles the group.
- **Ledger**: the single module holding all money math.

## User Stories

### Accounts
1. As a visitor, I want to sign up with email, password and display name, so that I can use the app.
2. As a user, I want to log in and log out, so that my groups stay private.
3. As a user, I want to choose a display name like a nickname, so that my friends recognise me without me sharing my legal name.
4. As a user, I want my display name to be allowed even if someone else has the same one, so that common names like "Aki" work.
5. As a visitor, I want a clear error if my display name is empty or longer than 50 characters, so that I can fix it.
6. As a visitor, I want a clear error if my email is already registered, so that I log in instead.

### Groups and invites
7. As a user, I want to create a group with a name, so that I can track a shared event.
8. As a group creator, I want to become the first member automatically, so that I can add expenses right away.
9. As a user, I want to see a list of my groups, so that I can open one quickly.
10. As a member, I want to copy an invite link for my group, so that I can send it to friends in any chat app.
11. As a logged-in user, I want to join a group by opening its invite link, so that joining takes one click.
12. As a logged-out visitor, I want an invite link to send me to sign up or log in and then join the group, so that I don't lose the invite.
13. As a user, I want opening an invite link twice to do nothing the second time, so that I don't become a duplicate member.
14. As a user who is not a member, I want a group's pages to be invisible to me (not found), so that groups stay private.
15. As a member, I want to see the list of members in join order, so that I know who is in the group.

### Expenses
16. As a member, I want to add an expense with an amount, description, payer and date, so that the group has a record of it.
17. As a member, I want to choose which members took part in an expense, so that only they share its cost.
18. As a member, I want all members selected as participants by default, so that the common case is fast.
19. As a member, I want the date to default to today on my own device, so that late-night entries don't land on the wrong day.
20. As a member, I want to type amounts with commas, like "1,200", so that I can enter them naturally.
21. As a member, I want full-width digits, like "１２００", converted automatically, so that a Japanese keyboard just works.
22. As a member, I want amounts with decimals, like "1200.5", rejected with a clear message, so that yen stays whole.
23. As a member, I want zero or negative amounts rejected, so that mistakes don't corrupt balances.
24. As a member, I want an expense with no participants rejected, so that every yen is owed by someone.
25. As a member, I want the payer to be required to be a group member, so that money can't be assigned to outsiders.
26. As a member, I want amounts shown with commas and a yen sign, like "¥1,200", so that they're easy to read.
27. As a member, I want to see the group's expenses newest first, with payer, amount and participants, so that I can review spending.
28. As a member, I want to see exactly how much each participant owes for an expense, so that the split is transparent.

### Splitting rule
29. As a participant, I want each expense split equally in whole yen, so that the split is fair.
30. As a participant, I want leftover yen given one each to participants in join order, so that the rule is predictable. Example: ¥1,000 among Aki (joined 1st), Ben (2nd), Cho (3rd) gives Aki ¥334, Ben ¥333, Cho ¥333.
31. As a participant, I want join order counted only among the expense's participants, so that someone not in the expense never gets leftover yen. Example: ¥1,001 among Ben and Cho gives Ben ¥501, Cho ¥500.
32. As a participant, I want the shares of every expense to always add up exactly to its amount, so that no yen is lost or created.

### Balances and settling up
33. As a member, I want to see each member's balance in the group, so that I know who owes and who is owed.
34. As a member, I want all balances in a group to add up to zero, so that I can trust the numbers.
35. As a member, I want a short list of suggested transfers ("Ben pays Aki ¥1,000"), so that we can settle with few payments.
36. As a member, I want to record a settlement (from, to, amount), so that balances update after someone pays back.
37. As a member, I want a settlement to be rejected if it's zero, negative, has decimals, or goes from a member to themselves, so that records stay valid.
38. As a member, I want everyone to show ¥0 after the suggested transfers are recorded, so that I know we're even.

### Portfolio and operations
39. As a reviewer (e.g. a hiring manager), I want a live URL, so that I can try the app without installing anything.
40. As a reviewer, I want a README with an ER diagram, design decisions and how AI tools were used, so that I understand the developer's thinking.
41. As a developer, I want every push to run the test suite and linter in CI, so that broken code is caught early.

## Implementation Decisions

### Stack
- Ruby on Rails 8, PostgreSQL, Hotwire (Turbo/Stimulus) for screens, Devise for authentication.
- RSpec for tests, RuboCop for linting, GitHub Actions for CI.

### Schema
- **users**: email (unique), encrypted password (Devise), display_name (required, 1–50 characters, not unique).
- **groups**: name (required), invite_token (unique, random, unguessable).
- **memberships**: user, group, timestamps. Unique index on (user, group). Created-at defines join order.
- **expenses**: group, payer (a user who is a member), amount_yen (integer, > 0), description (required), spent_on (date).
- **expense_shares**: expense, user (a participant), amount_yen (integer, ≥ 0). Unique index on (expense, user).
- **settlements**: group, from_user, to_user, amount_yen (integer, > 0), settled_on (date). From and to must differ and both be members.
- Foreign keys on every reference.

### Money
- All money is stored and computed as integer yen. Decimals are invalid input, never rounded.
- Input normalisation happens before validation: full-width digits become half-width, commas are removed. If anything non-digit remains, the input is invalid.
- Display formats with a yen sign and commas.

### Ledger (the money module)
One module owns all money math, with three operations and plain inputs and outputs (no HTTP, no views):
- **split**: given an amount and the participants in join order, returns each participant's share. Shares are the amount divided equally; the remainder is given one yen each to the earliest-joined participants. Shares always sum to the amount.
- **balances**: given a group's expenses, shares and settlements, returns each member's net balance (paid minus owed, adjusted by settlements sent and received). Balances sum to zero.
- **settle up**: given balances, returns transfer suggestions. Greedy: repeatedly match the member who owes the most with the member owed the most, for the smaller of the two amounts. After applying all suggestions, every balance is zero.

Controllers and models call the Ledger; they don't do money math themselves.

### Dates
- The browser sends its own local date as the default for an expense's date (option A, carried over from the earlier API design). The server clock is not used for "today".

### Access control
- Every group page, expense and settlement is scoped to groups the current user is a member of. Anything else returns not found (404), so non-members can't learn a group exists.

### Invites
- Each group has one invite link containing its invite token.
- A logged-in user opening it gets a membership (or nothing happens if they're already a member).
- A logged-out visitor is sent to sign up or log in and then joins.

### Deployment
- Web app on Render's free tier. It sleeps when idle, so the first visit can take 30–50 seconds; the README says so.
- Database on a permanent free Postgres provider (e.g. Neon; check current limits before choosing), not Render's free Postgres, which expires after 30 days.
- Everything stays free.

## Testing Decisions

- **Good tests check behaviour from the outside**: given these inputs, expect this output or this page. They don't check private methods or how the code is built inside, so refactoring doesn't break them.
- **Written test-first**: write the expected answer, see it fail, then make it pass.
- **Seam 1, the Ledger**: all money edge cases are tested here directly, with plain inputs and outputs. Fast and short. Cases include:
  - ¥1,000 among 3 → 334, 333, 333
  - ¥1,001 among 2 (Ben, Cho; Aki not participating) → Ben 501, Cho 500
  - ¥1,002 among 4 → 251, 251, 250, 250
  - ¥1 among 3 → 1, 0, 0
  - shares always sum to the amount
  - balances sum to zero
  - after applying settle-up suggestions, all balances are zero
- **Seam 2, HTTP request specs**: everything else, tested like a browser would use it. Cases include: sign-up validations, creating a group makes the creator a member, invite link joins once only, a non-member gets 404, amount input "１,２００" saves 1200, "1200.5" is rejected, a settlement to yourself is rejected.
- **One system spec** for the happy path: sign up, create a group, a second user joins by invite, add an expense, see balances, record the suggested settlement, see everyone at ¥0.
- **Prior art**: none yet (new repo). These first specs become the pattern for later ones.

## Out of Scope

- Unequal splits (custom amounts, percentages, shares by weight).
- Currencies other than JPY.
- Editing expenses; leaving a group; removing members; deleting groups.
- Receipt photos or file uploads.
- Email or push notifications.
- Name-only members without an account.
- An agent-facing API or MCP server, and persona-agent testing (possible later work).
- A native mobile app.

## Further Notes

- **Open questions**: Can an expense be deleted, and by whom (any member, or only the person who added it)? Should settlements be deletable? These aren't decided yet.
- This app is a solo portfolio piece for Rails developer applications. Its README should explain *why* it needs a database (shared data across devices, persistence, accounts, integrity rules), *why* money is stored as integer yen, and *why* there is one display name instead of first and last names.
- The developer writes the tests; AI tools help implement; the developer reviews and can explain every line. The Ledger's split operation is written by hand.
