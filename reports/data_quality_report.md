# Data quality report (generated; add your interpretation below each section)

## transaction_data: shape and columns
```
rows=2,595,732 cols=12
missing=set()
extra=set()
column order=['household_key', 'basket_id', 'day', 'product_id', 'quantity', 'sales_value', 'store_id', 'retail_disc', 'trans_time', 'week_no', 'coupon_disc', 'coupon_match_disc']
```

## transaction_data: column profile
```
                     dtype  nulls  blank_text  unique
basket_id            int64      0         0.0  276484
coupon_disc        float64      0         0.0     415
coupon_match_disc  float64      0         0.0      80
day                  int64      0         0.0     711
household_key        int64      0         0.0    2500
product_id           int64      0         0.0   92339
quantity             int64      0         0.0   11746
retail_disc        float64      0         0.0    2414
sales_value        float64      0         0.0    5502
store_id             int64      0         0.0     582
trans_time           int64      0         0.0    1440
week_no              int64      0         0.0     102
```

## product: shape and columns
```
rows=92,353 cols=7
missing=set()
extra=set()
column order=['product_id', 'manufacturer', 'department', 'brand', 'commodity_desc', 'sub_commodity_desc', 'curr_size_of_product']
```

## product: column profile
```
                       dtype  nulls  blank_text  unique
brand                 object      0         0.0       2
commodity_desc        object      0        15.0     308
curr_size_of_product  object      0     30607.0    4345
department            object      0        15.0      44
manufacturer           int64      0         0.0    6476
product_id             int64      0         0.0   92353
sub_commodity_desc    object      0        15.0    2383
```

## hh_demographic: shape and columns
```
rows=801 cols=8
missing=set()
extra=set()
column order=['age_desc', 'marital_status_code', 'income_desc', 'homeowner_desc', 'hh_comp_desc', 'household_size_desc', 'kid_category_desc', 'household_key']
```

## hh_demographic: column profile
```
                      dtype  nulls  blank_text  unique
age_desc             object      0         0.0       6
hh_comp_desc         object      0         0.0       6
homeowner_desc       object      0         0.0       5
household_key         int64      0         0.0     801
household_size_desc  object      0         0.0       5
income_desc          object      0         0.0      12
kid_category_desc    object      0         0.0       4
marital_status_code  object      0         0.0       3
```

## campaign_desc: shape and columns
```
rows=30 cols=4
missing=set()
extra=set()
column order=['description', 'campaign', 'start_day', 'end_day']
```

## campaign_desc: column profile
```
              dtype  nulls  blank_text  unique
campaign      int64      0         0.0      30
description  object      0         0.0       3
end_day       int64      0         0.0      28
start_day     int64      0         0.0      27
```

## campaign_table: shape and columns
```
rows=7,208 cols=3
missing=set()
extra=set()
column order=['description', 'household_key', 'campaign']
```

## campaign_table: column profile
```
                dtype  nulls  blank_text  unique
campaign        int64      0         0.0      30
description    object      0         0.0       3
household_key   int64      0         0.0    1584
```

## coupon: shape and columns
```
rows=124,548 cols=3
missing=set()
extra=set()
column order=['coupon_upc', 'product_id', 'campaign']
```

## coupon: column profile
```
            dtype  nulls  blank_text  unique
campaign    int64      0         0.0      30
coupon_upc  int64      0         0.0    1135
product_id  int64      0         0.0   44133
```

## coupon_redempt: shape and columns
```
rows=2,318 cols=4
missing=set()
extra=set()
column order=['household_key', 'day', 'coupon_upc', 'campaign']
```

## coupon_redempt: column profile
```
               dtype  nulls  blank_text  unique
campaign       int64      0         0.0      30
coupon_upc     int64      0         0.0     556
day            int64      0         0.0     328
household_key  int64      0         0.0     434
```

## transaction_data: duplicates
```
identical extra rows=0
rows repeating key ['basket_id', 'product_id']=0
```

## product: duplicates
```
identical extra rows=0
rows repeating key ['product_id']=0
```

## hh_demographic: duplicates
```
identical extra rows=0
rows repeating key ['household_key']=0
```

## campaign_desc: duplicates
```
identical extra rows=0
rows repeating key ['campaign']=0
```

## campaign_table: duplicates
```
identical extra rows=0
rows repeating key ['household_key', 'campaign']=0
```

## coupon: duplicates
```
identical extra rows=5,164
rows repeating key ['coupon_upc', 'product_id', 'campaign']=5,164
```

## coupon_redempt: duplicates
```
identical extra rows=0
rows repeating key ['household_key', 'day', 'coupon_upc', 'campaign']=0
```

## transaction_data without match in product on ['product_id']
```
0 of 2,595,732 rows
```

## coupon without match in product on ['product_id']
```
0 of 124,548 rows
```

## coupon without match in campaign_desc on ['campaign']
```
0 of 124,548 rows
```

## campaign_table without match in campaign_desc on ['campaign']
```
0 of 7,208 rows
```

## coupon_redempt without match in campaign_table on ['household_key', 'campaign']
```
0 of 2,318 rows
```

## coupon_redempt without match in coupon on ['coupon_upc', 'campaign']
```
0 of 2,318 rows
```

## hh_demographic without match in transaction_data on ['household_key']
```
0 of 801 rows
```

## Value distribution
```
                       count        mean          std     min   0.1%    1%   50%   99%      99.9%       max
quantity           2595732.0  100.428558  1153.436211    0.00   0.00  1.00  1.00  10.0  16943.538  89638.00
sales_value        2595732.0    3.104120     4.182274    0.00   0.00  0.20  2.00  20.0     45.470    840.00
retail_disc        2595732.0   -0.538705     1.249191 -180.00 -13.57 -4.99 -0.01   0.0      0.000      3.99
coupon_disc        2595732.0   -0.016416     0.216841  -55.93  -2.50 -0.50  0.00   0.0      0.000      0.00
coupon_match_disc  2595732.0   -0.002919     0.039690   -7.70  -0.50  0.00  0.00   0.0      0.000      0.00
```

## Sign checks (row counts)
```
                   negative     zero  positive
quantity                  0    14466   2581266
sales_value               0    18850   2576882
retail_disc         1303026  1292670        36
coupon_disc           36422  2559310         0
coupon_match_disc     17449  2578283         0
```

## Day range
```
1 to 711, days with sales=711
```

## Baskets linked to more than one value
```
household_key    0
day              0
store_id         0
```

## Largest quantities
```
    product_id  quantity  sales_value       department     commodity_desc
0      6534178     89638       250.00        KIOSK-GAS  COUPON/MISC ITEMS
1      6544236     85055       210.00  MISC SALES TRAN  COUPON/MISC ITEMS
2      6534178     61335       150.21        KIOSK-GAS  COUPON/MISC ITEMS
3      6534178     51912       110.00        KIOSK-GAS  COUPON/MISC ITEMS
4      6534178     48073       121.10        KIOSK-GAS  COUPON/MISC ITEMS
5      6534178     45475       100.00        KIOSK-GAS  COUPON/MISC ITEMS
6      6534178     41833       115.00        KIOSK-GAS  COUPON/MISC ITEMS
7      6534178     41686       100.00        KIOSK-GAS  COUPON/MISC ITEMS
8      6544236     41485        85.00  MISC SALES TRAN  COUPON/MISC ITEMS
9      6534178     39365        72.00        KIOSK-GAS  COUPON/MISC ITEMS
10     6534178     38348        71.67        KIOSK-GAS  COUPON/MISC ITEMS
11     6534178     37391        73.25        KIOSK-GAS  COUPON/MISC ITEMS
12     6534166     36140       112.00  MISC SALES TRAN  COUPON/MISC ITEMS
13     6534178     35999        71.60        KIOSK-GAS  COUPON/MISC ITEMS
14     6544236     35836        87.76  MISC SALES TRAN  COUPON/MISC ITEMS
15     6534178     35436        96.00        KIOSK-GAS  COUPON/MISC ITEMS
16     6534178     35384        85.59        KIOSK-GAS  COUPON/MISC ITEMS
17     6534178     35106        60.00        KIOSK-GAS  COUPON/MISC ITEMS
18     6534178     35077        76.78        KIOSK-GAS  COUPON/MISC ITEMS
19     6534178     34920        74.00        KIOSK-GAS  COUPON/MISC ITEMS
```

## Campaigns ending before they start
```
0
```

## Redemptions outside the campaign window
```
0
```

## Demographic coverage
```
801 demographic households; 2,500 transacting households
```