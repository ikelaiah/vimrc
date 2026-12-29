from services.customer_service import customer_name


def show_customer(customer_id):
    return "Customer: " + customer_name(customer_id)
