import requests

base_url = "http://localhost:8000/api/v1/auth"
test_user = {
    "email": "test@maxclass.com",
    "password": "securepassword123",
    "full_name": "Test User"
}

def run_test():
    print("Starting Auth Integration Test...\n")
    
    # 1. Register
    print("1. Testing Registration (POST /register)...")
    reg_response = requests.post(f"{base_url}/register", json=test_user)
    
    if reg_response.status_code == 201:
        print("Registration successful!")
        print(f"Response: {reg_response.json()}\n")
    elif reg_response.status_code == 409:
        print("User already exists. Proceeding to login...\n")
    else:
        print(f"Registration failed: {reg_response.status_code} - {reg_response.text}")
        return

    # 2. Login
    print("2. Testing Login (POST /token)...")
    login_data = {"username": test_user["email"], "password": test_user["password"]}
    login_response = requests.post(f"{base_url}/token", data=login_data)
    
    if login_response.status_code == 200:
        print("Login successful!")
        tokens = login_response.json()
        access_token = tokens.get("access_token")
        print(f"Received Access Token (truncated): {access_token[:20]}...\n")
    else:
        print(f"Login failed: {login_response.status_code} - {login_response.text}")
        return
        
    # 3. Get /me
    print("3. Testing Authenticated Route (GET /me)...")
    headers = {"Authorization": f"Bearer {access_token}"}
    me_response = requests.get(f"{base_url}/me", headers=headers)
    
    if me_response.status_code == 200:
        print("Get /me successful!")
        print(f"User Profile: {me_response.json()}\n")
        print("All tests passed successfully!")
    else:
        print(f"Get /me failed: {me_response.status_code} - {me_response.text}")

if __name__ == "__main__":
    run_test()
