## MCAP subscription

This project deploys to an MCAP Azure subscription, which has special rules.

- API keys are not allowed. Use Microsoft Entra ID (managed identity) by default.
- If a key is required, add the tag `SecurityControl=Ignore` to the resource, then enable key access (`disableLocalAuth: false`, or `allowSharedKeyAccess: true` for storage):

  `az tag update --resource-id <resource-id> --operation Merge --tags SecurityControl=Ignore`

- The tag lasts one day and is then removed. Reapply it and re-enable key access the next day.
- If key authentication that worked before now fails, check the tag first.
