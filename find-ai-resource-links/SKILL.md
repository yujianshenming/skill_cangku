---
name: find-ai-resource-links
description: Search multiple AI subscription, account, API relay, email, verification, and card-store aggregators for resources matching the user's requirements, then return verified direct product or purchase links with price, stock, compatibility, warranty, and risk notes. Use when the user asks to find, compare, source, or buy an AI-related resource; requests the cheapest in-stock matching offer; asks for a Codex-compatible, pre-verified, RT/CPA/JSON, subscription, API, email, or SMS-verification resource; or supplies a new resource website to add to the search list.
---

# Find AI Resource Links

Find matching AI resources across the maintained source registry and return concise, clickable links. Treat marketplace claims as seller-provided information, not independently verified guarantees.

## Prepare

Read [references/sources.md](references/sources.md) before searching. Use the Browser skill for interactive or JavaScript-rendered pages. Browse current pages rather than relying on remembered prices or stock.

Extract the user's hard requirements and preferences:

- Product or service
- Required compatibility or format
- Must-have features such as already verified, warranty, RT, CPA, JSON, or official recharge
- Budget, region, duration, and quantity
- Whether the user wants the cheapest option, the safest option, or a balance

**STOP CHECKPOINT:** If a missing requirement would materially change the product category, compatibility, warranty scope, delivery method, or ranking objective, ask one concise question and wait for the answer before searching. Otherwise make the narrowest reasonable assumption and state it.

## Search

1. Search every enabled source that covers the requested category. Prefer direct keyword or parameterized search URLs when the source registry documents them.
2. Open the relevant product/detail page when needed to obtain the final merchant link.
3. Confirm each candidate is currently visible, in stock, and explicitly matches every hard requirement.
4. Record the product name, current price, stock, relevant limitations, source page, final link, and update time when available.
5. Deduplicate identical merchant/product links found through multiple aggregators.
6. Choose the output mode from the request:
   - **Recommendation mode** (default): stop after finding up to three strong candidates.
   - **Exhaustive mode** (`all`, `every`, `complete`, `table`, `spreadsheet`, or `export`): retrieve every page from each relevant source, compare the reported total with the collected row count, deduplicate exact merchant/product URLs, and return or export the complete dataset. If pagination or a source cannot be completed, state the verified scope and missing portion instead of calling the result complete.

Never infer compatibility from a vague product name. For example, require an explicit Codex/support claim when Codex compatibility is mandatory. Exclude results marked as self-verification required, web-only, no relay, out of stock, or no warranty when those conditions conflict with the request.

## Failure Recovery

| Trigger | Primary recovery | Final fallback |
|---|---|---|
| Source times out or is unavailable | Try the next enabled source covering the same category | Report the failed source and verified scope; do not reuse stale price or stock as current |
| Browser or JavaScript rendering fails | Use the same source's public API or readable page data when available | Mark the source unchecked and continue; do not invent hidden results |
| Login, CAPTCHA, paywall, or access block appears | Stop interacting with that source and search other enabled sources | Disclose the block; never bypass it or submit credentials |
| Price, stock, warranty, or compatibility is missing | Open the merchant detail page and look for an explicit statement | Mark the field `unknown`; exclude the offer when the field is a hard requirement |
| Final merchant link is unreachable | Recheck the aggregator row once and try the next ranked candidate | Do not return the link as verified; report it only as a failed candidate when useful |

## Rank

Rank candidates in this order:

1. Satisfies all hard requirements
2. In stock and recently updated
3. Explicit compatibility and fewer operational risks
4. Warranty or seller operating history when shown
5. Lower total price

Do not present a suspiciously low price as equivalent to a normal subscription when it is actually a tutorial, shared account, trial, mirror, auxiliary service, unverified account, or partial product.

## Report

Lead with the best match. For each candidate include:

- Product and current price
- Why it matches
- Important limitation or warranty
- Clickable final purchase link
- Aggregator source

State the check time because prices and stock change. Add a short warning that third-party marketplace claims and after-sales terms must be confirmed on the merchant page. Do not purchase, log in, submit personal data, or bypass access controls.

If nothing satisfies all hard requirements, say so directly and show at most two near matches with the exact failed condition.

## Maintain Sources

When the user supplies a new source, inspect it read-only, determine its coverage, search controls, detail-page pattern, final-link pattern, login requirement, and availability. Update `references/sources.md` only when the user asks to add or maintain the Skill. Preserve unavailable sources as disabled entries so they can be rechecked later.
