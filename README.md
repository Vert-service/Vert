# ⚽ Vert — AI-Powered Soccer Match & Title Probability Platform

> **Beyond raw numbers.** Real-time soccer probability tracking, contextual AI explanations, and interactive season simulations.

**Vert** is an AI-powered platform for predicting the outcomes of soccer matches and championship races. Instead of dumping static percentages or raw statistics, it tracks how probabilities shift in real time and uses AI to explain *why* those shifts happen—turning complex predictive modeling into an intuitive, interactive experience for fans and analysts.

---

## ✨ Why Vert?

Most prediction platforms stop at *"Team A has a 42% chance to win."* Vert focuses on **context, volatility, and interactivity**:

* **Living Probabilities:** Watch win, top-4, and relegation odds move live as matches unfold.
* **AI-Driven Context:** Understand the *cause* behind probability swings in plain language.
* **Hands-On Simulation:** Flip match outcomes or toggle hypothetical scenarios to see the ripple effect instantly.
* **Fan vs. Algorithm:** Pit AI forecasts against community predictions and track fan bias.

---

## 🚀 Key Features

### 1. Core Engine: Living Probabilities & Context
- **Matchday Live Tracker**
- **AI Briefing ("Butterfly Effect" Analysis)**
- **Path to Glory Roadmap**

### 2. Killer Content: Interactive "What-If" Simulator
- **Drag-and-Drop Season Simulator**
- **Scenario Lab (Virtual Patch Mode)**
- **Shareable Result Cards**

### 3. Retention & Community: Play & Compete
- **AI vs. Crowd Wisdom**
- **Prediction Portfolio & Tier System**
- **Overconfidence Index**

---

## 💳 구독 결제 설정 (RevenueCat)

키를 넣지 않고 실행하면 구독 버튼은 "결제 출시 예정"으로 남습니다.

1. **스토어 상품 (월 구독)**: App Store Connect 에서 플러스·프로는 같은 구독 그룹(프로가 상위), 크리에이터는 별도 그룹으로 만듭니다. Google Play Console 에도 같은 상품 3개를 만듭니다.
2. **RevenueCat**: entitlement `plus`·`pro`·`creator` 를 만들어 상품을 연결하고, 현재(current) Offering 에 패키지 `plus`·`pro`·`creator` 를 담습니다.
3. **서버**: Vert-server `.env` 의 `REVENUECAT_SECRET_KEY`, `REVENUECAT_WEBHOOK_AUTH` 를 채우고 웹훅 주소를 `/api/webhooks/revenuecat/` 로 등록합니다.
4. **앱 실행·빌드**:

```bash
flutter run --dart-define=REVENUECAT_IOS_KEY=appl_xxx --dart-define=REVENUECAT_ANDROID_KEY=goog_xxx --dart-define=PRIVACY_URL=https://example.com/privacy
```
