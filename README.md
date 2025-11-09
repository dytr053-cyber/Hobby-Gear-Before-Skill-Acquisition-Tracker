# Hobby Gear Before Skill Acquisition Tracker

A humorous yet insightful smart contract system designed to track the age-old phenomenon where hobbyists acquire gear far faster than they acquire the actual skills to use it.

## Overview

This project implements a blockchain-based tracking system that monitors and measures the gap between equipment purchases and actual skill development. Built on the Stacks blockchain using Clarity smart contracts, it provides transparent, immutable records of hobby-related behavior patterns.

## The Problem

Every hobby enthusiast knows the feeling: you buy the best camera before taking your first photo, invest in professional woodworking tools before making your first cut, or purchase premium camping gear that sits unused in your garage. This system brings accountability and humor to that universal experience.

## Smart Contracts

### 1. unboxing-to-practice-latency
Measures the time delay between unboxing new gear and actually using it for skill development.

**Key Features:**
- Track gear purchases with timestamps
- Record first practice attempts
- Calculate latency periods
- Generate statistics on procrastination patterns
- Award "badges" for various latency milestones

### 2. youtube-tutorial-loop-detector
Detects when users are stuck in an infinite loop of watching tutorials without actually practicing.

**Key Features:**
- Log tutorial viewing sessions
- Track actual practice time
- Detect infinite tutorial consumption patterns
- Calculate watch-to-practice ratios
- Flag users trapped in "tutorial hell"

## Use Cases

- **Personal Accountability**: Track your own hobby gear acquisition vs. skill development
- **Community Challenges**: Compare your ratios with other hobby enthusiasts
- **Gamification**: Earn achievements for breaking out of tutorial loops or actually using your gear
- **Data Analysis**: Understand purchasing and learning behavior patterns

## Technical Stack

- **Blockchain**: Stacks
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Testing**: Clarinet built-in testing tools

## Getting Started

### Prerequisites
- Clarinet installed
- Stacks wallet
- Basic understanding of Clarity smart contracts

### Installation

```bash
git clone <repository-url>
cd Hobby-Gear-Before-Skill-Acquisition-Tracker
clarinet check
```

### Testing

```bash
clarinet test
```

### Deployment

```bash
clarinet deploy
```

## Contract Architecture

Both contracts follow a simple, clean architecture:
- Data maps for storing user records
- Public functions for logging activities
- Read-only functions for querying statistics
- Helper functions for calculations
- No cross-contract dependencies for simplicity

## Data Privacy

All tracking is user-initiated. The system doesn't track your purchases or viewing habits automatically - you log them yourself for accountability purposes.

## Contributing

Contributions are welcome! Whether you want to add new tracking metrics, improve the detection algorithms, or add new features, feel free to submit a pull request.

## License

MIT License - Feel free to use this for your own hobby accountability needs.

## Disclaimer

This project is meant to be lighthearted and humorous while providing actual utility. We've all been guilty of buying gear before skills. This just helps us laugh about it while potentially improving our behavior.

---

*"The best time to use your gear was when you bought it. The second best time is now."*
