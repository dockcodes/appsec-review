# OWASP coverage map
Every category of every edition -> check IDs in `checks/`. Editions: 2003, 2004, 2007, 2010, 2013, 2017, 2021, 2025 (not yearly).
Prefixes: AC access-control; BL abuse-cases; INJ injection; XSS xss; AUTH auth-session; CRY crypto-data; CFG config; SC supply-chain; INT integrity; RF request-forgery; FILE files; LOG logging; ERR errors-resilience; DES design; AI llm-agents; AGT agent-config; stack files in `checks/stacks/` (WP, PS, JML, DRU, MAG, PHP, LAR, SYM, YII, NODE, NEXT, NUXT, ELEC, REACT, VUE, SVLT, NG, PY, DJ, FLK, FAPI, RB, RAILS, GO, JAVA, SPR, NET, RS, CPP, MOB, INFRA, PROTO)

## Top 10 Web
**2025:** A01 Broken Access Control -> AC, BL1-BL4, BL9, BL12, RF1-2, FILE3; A02 Security Misconfiguration -> CFG; A03 Software Supply Chain Failures -> SC; A04 Cryptographic Failures -> CRY; A05 Injection -> INJ, XSS; A06 Insecure Design -> DES, BL; A07 Authentication Failures -> AUTH, BL5-BL6; A08 Software or Data Integrity Failures -> INT, SC5-7; A09 Security Logging & Alerting Failures -> LOG; A10 Mishandling of Exceptional Conditions -> ERR

**2021:** A01 Broken Access Control (incl. CSRF, open redirect, path traversal) -> AC, RF3-5, FILE3; A02 Cryptographic Failures -> CRY; A03 Injection (incl. XSS) -> INJ, XSS; A04 Insecure Design -> DES; A05 Security Misconfiguration (incl. XXE) -> CFG, INJ5; A06 Vulnerable and Outdated Components -> SC1-4, SC8; A07 Identification and Authentication Failures -> AUTH; A08 Software and Data Integrity Failures (incl. deserialization) -> INT, SC5-7; A09 Security Logging and Monitoring Failures -> LOG; A10 Server-Side Request Forgery -> RF1-2

**2017:** A1 Injection -> INJ; A2 Broken Authentication -> AUTH; A3 Sensitive Data Exposure -> CRY; A4 XML External Entities -> INJ5, CFG8; A5 Broken Access Control -> AC; A6 Security Misconfiguration -> CFG; A7 XSS -> XSS; A8 Insecure Deserialization -> INT1; A9 Using Components with Known Vulnerabilities -> SC1; A10 Insufficient Logging & Monitoring -> LOG

**2013:** A1 Injection -> INJ; A2 Broken Authentication and Session Management -> AUTH; A3 XSS -> XSS; A4 Insecure Direct Object References -> AC2; A5 Security Misconfiguration -> CFG; A6 Sensitive Data Exposure -> CRY; A7 Missing Function Level Access Control -> AC3; A8 CSRF -> RF3-4; A9 Using Components with Known Vulnerabilities -> SC1; A10 Unvalidated Redirects and Forwards -> RF5

**2010:** A1 Injection -> INJ; A2 XSS -> XSS; A3 Broken Authentication and Session Management -> AUTH; A4 Insecure Direct Object References -> AC2; A5 CSRF -> RF3-4; A6 Security Misconfiguration -> CFG; A7 Insecure Cryptographic Storage -> CRY3-5; A8 Failure to Restrict URL Access -> AC1, AC3, AC9; A9 Insufficient Transport Layer Protection -> CRY2; A10 Unvalidated Redirects and Forwards -> RF5

**2007:** A1 XSS -> XSS; A2 Injection Flaws -> INJ; A3 Malicious File Execution -> FILE7, INJ4; A4 Insecure Direct Object Reference -> AC2; A5 CSRF -> RF3-4; A6 Information Leakage and Improper Error Handling -> ERR2, CFG1; A7 Broken Authentication and Session Management -> AUTH; A8 Insecure Cryptographic Storage -> CRY3-5; A9 Insecure Communications -> CRY2; A10 Failure to Restrict URL Access -> AC1, AC3

**2004:** A1 Unvalidated Input -> INJ8, DES; A2 Broken Access Control -> AC; A3 Broken Authentication and Session Management -> AUTH; A4 XSS -> XSS; A5 Buffer Overflow -> ERR8; A6 Injection Flaws -> INJ; A7 Improper Error Handling -> ERR; A8 Insecure Storage -> CRY; A9 Application Denial of Service -> ERR4-5, ERR9; A10 Insecure Configuration Management -> CFG

**2003:** A1 Unvalidated Parameters -> INJ8; A2 Broken Access Control -> AC; A3 Broken Account and Session Management -> AUTH; A4 XSS Flaws -> XSS; A5 Buffer Overflows -> ERR8; A6 Command Injection Flaws -> INJ3; A7 Error Handling Problems -> ERR; A8 Insecure Use of Cryptography -> CRY; A9 Remote Administration Flaws -> CFG4-5, AC10; A10 Web and Application Server Misconfiguration -> CFG

## API Security Top 10
**2023:** API1 BOLA -> AC2; API2 Broken Authentication -> AUTH; API3 BOPLA -> AC4, BL1; API4 Unrestricted Resource Consumption -> ERR4-5, ERR9; API5 BFLA -> AC3; API6 Unrestricted Access to Sensitive Business Flows -> DES1, BL13-BL14; API7 SSRF -> RF1; API8 Security Misconfiguration -> CFG; API9 Improper Inventory Management -> CFG7; API10 Unsafe Consumption of APIs -> INT5

**2019:** API1 BOLA -> AC2; API2 Broken User Authentication -> AUTH; API3 Excessive Data Exposure -> AC4; API4 Lack of Resources & Rate Limiting -> ERR4-5; API5 BFLA -> AC3; API6 Mass Assignment -> AC4; API7 Security Misconfiguration -> CFG; API8 Injection -> INJ; API9 Improper Assets Management -> CFG7; API10 Insufficient Logging & Monitoring -> LOG

## LLM Applications Top 10 (2025)
LLM01 Prompt Injection -> AI1; LLM02 Sensitive Information Disclosure -> AI4; LLM03 Supply Chain -> AI8, SC10; LLM04 Data and Model Poisoning -> AI7; LLM05 Improper Output Handling -> AI3, XSS8; LLM06 Excessive Agency -> AI2; LLM07 System Prompt Leakage -> AI5; LLM08 Vector and Embedding Weaknesses -> AI4; LLM09 Misinformation -> AI11; LLM10 Unbounded Consumption -> AI6, ERR5

## Agentic Applications Top 10 (2026, published Dec 2025)
ASI01 Agent Goal Hijack -> AI1; ASI02 Tool Misuse & Exploitation -> AI2; ASI03 Identity & Privilege Abuse -> AI2, AI9; ASI04 Agentic Supply Chain Vulnerabilities -> AI8; ASI05 Unexpected Code Execution -> AI3; ASI06 Memory & Context Poisoning -> AI7; ASI07 Insecure Inter-Agent Communication -> AI9; ASI08 Cascading Failures -> AI10; ASI09 Human-Agent Trust Exploitation -> AI11; ASI10 Rogue Agents -> AI10

## Business logic, agents, mobile (beyond the Top 10 lists)
**WSTG Business Logic Testing (WSTG-BUSL-01...09):** data validation & forged requests -> BL1-BL3, INT3; integrity checks -> INT4, BL3; process timing / number of uses -> BL13, INT6; circumvention of workflows -> AC7, BL14; application misuse defenses -> DES1, BL13; file upload -> FILE; payment functionality -> BL14, INT2.
**Identity transitions (ASVS V3 session management, V2 authentication):** session state across login/logout/impersonation/tenant switch -> BL4, AUTH6, AC10; all login paths enforce the same factors -> BL6, AUTH17; account linking -> BL5, AUTH11; SAML -> AUTH16.
**Infrastructure trust:** trusted proxies / client IP -> BL7, CFG8, INFRA; shared caching -> BL8, INT9; live config drift -> BL17, posture mode.
**Agentic Top 10 2026 in the development toolchain:** ASI01 Goal Hijack via instruction files and external content -> AGT4-AGT5; ASI02/ASI03 Tool Misuse, Identity & Privilege Abuse -> AGT1, AGT6-AGT7; ASI04 Agentic Supply Chain -> AGT2, AGT9; ASI05 Unexpected Code Execution -> AGT3.
**Mobile Top 10 (2024):** M1 Improper Credential Usage -> MOB2, MOB3; M2 Inadequate Supply Chain Security -> MOB10, SC; M3 Insecure Authentication/Authorization -> MOB1, MOB9; M4 Insufficient Input/Output Validation -> MOB6, MOB7; M5 Insecure Communication -> MOB4; M6 Inadequate Privacy Controls -> MOB8, CRY1; M7 Insufficient Binary Protections -> MOB8; M8 Security Misconfiguration -> MOB5, MOB8; M9 Insecure Data Storage -> MOB3; M10 Insufficient Cryptography -> CRY, MOB3.
