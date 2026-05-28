select 
	customer_id
	, customer_type
	, age
	, city
	, region
	, branch_id
	, r_score
	, f_score
	, m_score
	, rfm
	, case when r_score >= 4 and f_score >=4 and m_Score >= 4 then 'Champions'
		when f_score >= 3 then 'Loyal customers'
		when r_score = 5  then 'New customers'
		when m_score = 5 and r_score <=2 then 'At risk'
		when rfm = '111' then 'Lost'
		else 'Potential loyalists' end as segmentation
from
	(
	select 
		customer_id
		, customer_type
		, age
		, city
		, region
		, branch_id
		, r_score
		, f_score
		, m_score
		, concat(r_Score, f_Score, m_Score) as rfm
	from
		(
		select  
			customer_id
			, customer_type
			, age
			, city
			, region
			, branch_id
			, NTILE(5) over (order by datediff(day, Last_Active_Day, getdate()) desc) as r_score
			, NTILE(5) over (order by no_txn) as f_score
			, NTILE(5) over (order by 0.5*Avg_Txn_Amt+0.3*Recent_Bal+0.2*Recent_Investment_Bal) as m_score
		from
			( 
			select
				c.Customer_ID
				, case when c.Customer_Type is null then 'Others' else c.Customer_Type end as Customer_Type
				, c.Age
				, b.City
				, b.Region
				, c.Branch_ID
				, max(t.transaction_date) as Last_Active_Day
				, count(t.Transaction_ID) as No_Txn
				, avg(t.Transaction_Amount) as Avg_Txn_Amt
				, max(t1. Total_Balance) as Recent_Bal
				, max(t1.Investment_Amount) as Recent_Investment_Bal
			from bankcustomersegmentation.dbo.fact_transaction t
				left join bankcustomersegmentation.dbo.dim_customer c
				on t.Customer_ID = c.Customer_ID
				left join bankcustomersegmentation.dbo.dim_branch b
				on c.Branch_ID = b.Branch_ID
				left join 
				(select customer_id, total_balance, investment_amount, ROW_NUMBER() over(partition by customer_id order by transaction_date desc) as rn
				from bankcustomersegmentation.dbo.fact_transaction 
				) t1
				on t.customer_id = t1.customer_id and t1.rn = 1
			group by c.Customer_ID
				, c.Customer_Type
				, c.Age
				, b.City
				, b.Region
				, c.Branch_ID
			) z
		) rfm
	) a