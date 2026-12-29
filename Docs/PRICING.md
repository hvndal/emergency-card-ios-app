# Pricing: paid once, three tiers

No in-app purchases and no subscription. The tiers follow local spending power; the grouping is a judgement
call, so move countries as you like.

| Tier | Price | Where |
| --- | --- | --- |
| 1 (base) | **US $3.99** | United States, and every country not listed below |
| 2 | about **US $2.49** | Portugal, Greece, Poland, Czechia, Slovakia, Hungary, Romania, Bulgaria, Croatia, Latvia, Lithuania, Estonia, Serbia, Montenegro, North Macedonia, Albania, Bosnia and Herzegovina, Moldova, Russia, Belarus, Kazakhstan, Georgia, Armenia, Azerbaijan, Turkey, China mainland, Malaysia, Thailand, Mexico, Brazil, Argentina, Chile, Colombia, Peru, Uruguay, Paraguay, Ecuador, Costa Rica, Panama, Dominican Republic, Jamaica, South Africa, Mauritius, Botswana |
| 3 | about **US $0.99** | India, Pakistan, Bangladesh, Nepal, Sri Lanka, Indonesia, Vietnam, Philippines, Cambodia, Laos, Egypt, Morocco, Algeria, Tunisia, Nigeria, Kenya, Ghana, Uganda, Tanzania, Rwanda, Zambia, Angola, Cameroon, Senegal, Bolivia, Honduras, El Salvador, Ukraine, Uzbekistan, Kyrgyzstan |

## Set it in App Store Connect

1. Your app > Pricing and Availability > Price Schedule > **Add Pricing**.
2. Base country **United States**, price **$3.99**. Apple fills in the other 174 storefronts.
3. On the comparison screen, choose your own price for each tier 2 and tier 3 country: the local price point
   closest to $2.49 or $0.99 at that day's exchange rate, tax included.
4. Skip any country above that the list of storefronts doesn't offer.

Prices you set by hand are **not** adjusted by Apple when exchange rates or taxes change. Check them twice a
year.

[Apple: set a price](https://developer.apple.com/help/app-store-connect/manage-app-pricing/set-a-price)
