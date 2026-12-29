from repositories.customer_repository import find_customer


def customer_name(customer_id):
    customer = find_customer(customer_id)
    return customer["name"] if customer else "Unknown"
