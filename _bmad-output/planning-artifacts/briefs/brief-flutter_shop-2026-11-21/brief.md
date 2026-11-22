---
title: Product Brief — Computer Shop App
status: final
created: 2026-11-21
updated: 2026-11-21
---

# Product Brief: Computer Shop App

## Executive Summary

A Flutter app for Android that lets a shopper browse a computer store, compare machines, and place an order — plus an admin surface for managing the catalog and the order queue. It is a university project built by a two-person team, delivered as complete source code in a single night.

Firebase supplies accounts and shared data so the shop behaves like a real one: an admin adds a product and shoppers see it. Everything else is deliberately minimal — the app does exactly the features a shop needs, with a flat, modern, rounded visual language and no decoration that costs build time.

## The Problem

Buying a computer is a specification decision, not a fashion decision. Shoppers hold three tabs open — a store, a review thread, a spec comparison site — because no single place lets them see what they are actually choosing between. A generic product grid with a photo and a price erases the only thing that makes a computer purchase different: the hardware.

## The Solution

A catalog with search and price sorting, a product detail page that reads like a spec sheet, and a side-by-side comparison of two machines across five fixed specs (CPU, RAM, storage, GPU, battery). A local cart that survives app restarts, an order written to Firestore, an order history, and a local notification on confirmation. Admins get product CRUD, a demo-data seeder, the full order queue, and order status changes.

## Who This Serves

**The shopper** — a student or first-time buyer who knows their budget but not their specs. Success is comparing two machines and ordering in under two minutes without leaving the app.

**The admin** — the store owner, one person, working from a phone. Success is adding a product in under a minute and seeing an order move from pending to shipped.

**The grader** — a stakeholder with a checklist. Success is a project that runs from a clean checkout, enforces its own permissions, and can explain every decision in it.

## Scope

**In:** email/password auth · first-account-becomes-admin bootstrap · catalog with search and price sort · product detail · five-row comparison · local cart · checkout · Firestore orders · order history · local notification on confirmation · admin product CRUD · demo data seeder · order queue with status change · Firestore security rules.

**Out:** payments · stock reservation · reviews and ratings · wishlist · push notifications (FCM) · image upload · multi-language · iOS polish · offline sync · dynamic spec attributes.

## Success Criteria

- A fresh clone with placeholder Firebase config runs on an Android device after one `flutterfire configure`.
- A new user can register, browse, search, compare two products, add to cart, order, and find that order in their history.
- The first registered account can add a product, and that product appears in the shopper catalog.
- Security rules reject a product write from a non-admin account.
- Every screen survives an empty, a loading, and an error state without looking broken.

## Constraints and Assumptions

- Two developers, one night, Android only, code-only hand-in.
- The Firebase project is provisioned by the owner afterwards; the app ships with placeholder configuration and a documented setup step.
- Product imagery comes from network URLs with a graceful fallback; no asset pipeline.

## Vision

If it earns more time: real stock counts, a saved-comparison list, order tracking, and a proper product image pipeline. None of that is in tonight's build, and none of it is required for the app to be complete.
