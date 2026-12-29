# TODO: Compare inactive customer handling with sql/customers.sql.
CUSTOMERS = {42: {"name": "Avery", "active": True}}


def find_customer(customer_id):
    return CUSTOMERS.get(customer_id)
