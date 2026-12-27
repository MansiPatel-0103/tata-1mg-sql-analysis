# Tata 1mg Case Study: SQL Business Analysis

A MySQL project that answers 16 business questions for an online pharmacy: what sells, where deliveries are late, which medicines ran out, and which customers matter most.

> **Note:** This is a learning case study. The data is **simulated for teaching** and is not real Tata 1mg data. The project is not connected to Tata 1mg.

## The business problem

The company sells medicines, lab tests and doctor consults in 15 Indian cities. Different teams need answers from the data:

- **Operations:** Which cities break the 60-minute express delivery promise?
- **Category and supply:** Was the 2026 fever season a national rise or a regional one, and what ran out of stock?
- **Labs:** Where did fever test bookings jump, and when?
- **Marketing:** Do customers save money by switching to generic medicines?

## Key findings

**1. Late express delivery is mainly a Pune problem.** 28.2% of Pune's express orders took more than 60 minutes. Every other express city is between 6% and 8%. Pune is worst from 6pm to 10pm, when 38.8% are late.

![Late express delivery by city](images/late_express_by_city.png)

**2. The fever season hit North India hardest.** Fever & Cold sales in Sep–Oct grew 98.5% in the North compared with the year before. Other regions grew 25% to 46%.

![Fever and cold sales growth by region](images/fever_sales_growth_by_region.png)

**3. Fever test bookings rose city by city.** They jumped in Delhi in week 38, Jaipur in week 39 and Lucknow in week 40.

![Fever test bookings by week](images/fever_test_wave.png)

**4. Fever medicines ran out in Delhi and Gurugram.** In Sep–Oct 2026, the same three products (Hydrolyte ORS, Koflin DX Syrup and Feverol 650) were out of stock in both cities.

**5. Lab tests are the fastest-growing business.** Revenue grew 53.7% (Jan–Oct 2026 vs Jan–Oct 2025), against 28.8% for pharmacy and 31.9% for doctor consults.

**6. A small group of customers brings much of the revenue.** The top 10% of buyers bring 34.6% of pharmacy revenue.

**7. Generics save customers money.** Customers saved ₹7.78 lakh by switching. Diabetes patients saved the most (₹2.75 lakh).

**8. Half of the regular diabetes customers did not order in October.** 503 of 1,008 customers with 3 or more diabetes orders placed no order in October 2026.

## Recommendations

1. **Fix Pune's evening delivery first.** Add riders from 6pm to 10pm and review the local store network.
2. **Stock fever medicines in Delhi and Gurugram before September**, especially the three products that ran out.
3. **Use Delhi as an early warning.** When fever tests jump there, prepare lab staff in Jaipur and Lucknow. This pattern comes from one season, so check it again next year.
4. **Send refill reminders to regular diabetes customers**, and show them how much a generic would save.

## Database

9 linked tables, about 1.18 lakh rows, from 1 January 2025 to 31 October 2026.

```mermaid
erDiagram
    cities ||--o{ customers : "live in"
    cities ||--o{ phlebotomists : "work in"
    customers ||--o{ orders : place
    customers ||--o{ lab_bookings : book
    customers ||--o{ consultations : book
    orders ||--o{ order_items : contain
    products ||--o{ order_items : "sold as"
    lab_tests ||--o{ lab_bookings : "booked as"
    phlebotomists ||--o{ lab_bookings : collect
```

## SQL skills used

| Skill | Questions |
|---|---|
| Joins (up to 5 tables) | Q2 to Q12 |
| CASE and conditional totals | Q1, Q3, Q4, Q7 to Q9, Q11, Q13, Q14 |
| CTEs (`WITH`) | Q3 to Q5, Q7, Q9, Q12, Q14 to Q16 |
| Window functions (`LAG`, `DENSE_RANK`, `NTILE`, `SUM() OVER`) | Q2, Q5, Q7, Q15, Q16 |
| Date functions (`TIMESTAMPDIFF`, `YEARWEEK`, `HOUR`) | Q3, Q5, Q9 |
| `EXISTS` and `NOT EXISTS` | Q12, Q16 |
| `UNION ALL` | Q14 |

## Files

| File | What it does |
|---|---|
| `data/tata1mg_db.sql` | Creates the database and loads the data |
| `sql/01_data_checks.sql` | 6 checks that the data can be trusted |
| `sql/02_business_questions.sql` | Q1 to Q8: main business questions |
| `sql/03_extra_questions.sql` | Q9 to Q16: extra questions |
| `images/` | Charts used on this page |

## How to run it

1. Install MySQL 8.0 and MySQL Workbench.
2. Open `data/tata1mg_db.sql` and run it.
3. Open the files in `sql/` in order and run them.

## Credits

The dataset and questions Q1 to Q13 come from the Tata 1mg SQL project by Ayushi Jain (WsCube Tech live session). The data checks, Q14 to Q16, charts, findings and recommendations were added for this project.
