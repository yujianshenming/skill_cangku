# Source Registry

Search only enabled sources by default. Prices, inventory, and page structures are dynamic; verify them live.

## Enabled

### PriceAI

- URL: https://priceai.cc/channels
- Coverage: AI subscriptions, accounts, email, SMS verification, official prices, official APIs, and relay APIs.
- Search: Use the page search and category filters. Product pages use `/products/<slug>`.
- Final link: Open a product page and extract the matching row's purchase URL.
- Strengths: Large inventory, stock counts, update times, warranty-price signal, and seller operating-history hints.
- Caution: The headline minimum may be a partial service or may not include warranty. Read the original product name.

### BuyGPTPuls

- URL: https://buygptpuls.com/
- Coverage: Aggregated card-store goods plus OpenAI SMS, GPT registration, PP, iDEAL, and UPI helper sub-sites.
- Search: Keyword; optional name/detail/category/store scope; status, inventory, price, seller, and sort controls.
- Final link: Extract the product result's merchant URL.
- Strengths: Detailed search controls and direct source discovery.
- Caution: Some submissions or features may require Telegram login. Do not log in unless the user explicitly requests and authorizes it.

### CardNav

- URL: https://cardnav.xyz/
- Coverage: Card-store products, API relays, official subscription price comparisons, model rankings, guides, and tools.
- Search: Use `/shops?q=<encoded query>` for card-store products; use `/llm-gateway` for API relays.
- Final link: Open the filtered shop result and extract its merchant/purchase URL.
- Strengths: Broadest category coverage; useful for finding model support, API relays, and resource tools.
- Caution: Sponsored links and affiliate URLs are present. Label them when relevant and do not rank sponsorship as quality evidence.

### AIbijia

- URL: https://aibijia.org/
- Coverage: ChatGPT, Gemini, Claude Code, Grok, card-store offers, and official subscriptions.
- Search: Filter by platform/keyword and price range.
- Final link: Product cards usually point directly to merchant purchase pages.
- Strengths: Fast direct-link extraction and readable product-condition text.
- Caution: In-stock and out-of-stock products may appear together. Verify state before returning a link.

### AIYoGPT

- URL: https://aiyogpt.cn/cat/2
- Site name: AI科技城.
- Coverage: AI subscription products, including ChatGPT Plus recharge keys and related automatically delivered goods.
- Search: Browse the category page and open matching product pages at `/item/<id>`.
- Final link: Return the matching `https://aiyogpt.cn/item/<id>` product URL.
- Strengths: Product pages expose delivery method, sales count, stock, selectable warranty tiers, price, and product details.
- Caution: The category page may respond slowly. Verify current stock, selected warranty tier, final price, and redemption conditions on the product page.
