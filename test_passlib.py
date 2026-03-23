import sys
from passlib.context import CryptContext

try:
    pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")
    print(pwd_context.hash("SenhaSegura@2024"))
except Exception as e:
    print(f"ERROR: {type(e).__name__}: {str(e)}")
