# Retail Analytics Platform

An end-to-end data analytics platform for a fictional omnichannel retail company, built to replicate the workflow of a real retail analytics environment.

The project covers the complete pipeline from operational data generation and PostgreSQL warehousing to analytical SQL and Power BI business reporting.

---

## Overview

Retail businesses generate data across multiple operational areas such as:

- Customers
- Orders and sales
- Products and categories
- Stores and warehouses
- Payments
- Shipments
- Returns
- Inventory
- Procurement
- Suppliers
- Promotions

The objective of this project is to integrate these interconnected datasets into a centralized analytical warehouse and use them to answer practical business questions.

---

## Business Questions

The analysis focuses on questions such as:

### Sales

- How is revenue trending over time?
- Which products and categories generate the most revenue?
- Which stores perform best?
- How does online performance compare with physical stores?
- What is the average order value?
- How concentrated is revenue among top products?

### Customers

- Who are the highest-value customers?
- How many customers are repeat purchasers?
- What is the repeat customer rate?
- How does customer activity change over time?
- How do customer cohorts retain over subsequent months?

### Inventory & Supply Chain

- Which warehouses have the highest inventory?
- Which products are approaching their reorder point?
- Where is stockout risk concentrated?
- Which suppliers have poor fulfillment rates?
- Which suppliers have frequent delivery delays?
- Which product categories have high return rates?

### Promotions & Data Quality

- Which promotions generate the most associated revenue?
- How much discount is being given?
- Are inventory and procurement records internally consistent?
- Are sales records missing important dimension relationships?
- Do completed orders reconcile with their payments?

---

# Architecture

```text
                    Python
              Data Generation
                     │
                     ▼
              Raw CSV Datasets
                     │
                     ▼
              PostgreSQL Raw Layer
                     │
                     ▼
             Analytical Warehouse
                  Star Schema
                     │
          ┌──────────┴──────────┐
          ▼                     ▼
     Analytical SQL          Power BI
          │                     │
          └──────────┬──────────┘
                     ▼
              Business Insights
```
