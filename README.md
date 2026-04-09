# MediPackages — User Workflow

```mermaid
flowchart TD
    A["🚀 Open App"] --> B["🔐 Login\n(Email / Google)"]
    B --> C["📋 Onboarding\n(First time only)"]
    C --> D["🏠 Home Screen"]

    D --> E{"Search Mode"}

    E -->|"🔍 Normal"| F["Type keyword / code"]
    F --> G["Browse filtered packages"]
    G --> H["View Package Details"]
    H --> I["Add to Package List"]

    E -->|"🧠 Smart"| J["Type clinical query"]
    J --> K["AI Step-by-Step\nGuided Selection"]
    K --> L["AI Recommends\nPackages"]
    L --> I

    I --> M["🛒 Cart\n(Package List)"]
    M --> N["Generate Checklist"]
    N --> O["📋 Check off documents\n(Pre-Auth + Claim)"]
    O --> P["Select Patient Type\n(Pediatric / Adult)"]
    P --> Q["✅ Done!"]
    Q --> D
```
