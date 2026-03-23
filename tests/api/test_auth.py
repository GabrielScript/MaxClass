"""
MaxClass — Testes de Integração do Router de Autenticação.
Cobre todos os endpoints do /api/v1/auth com casos de sucesso e falha.

Rota                            Método  Código Esperado
/api/v1/auth/register           POST    201 (sucesso) / 409 (email duplicado) / 422 (dados inválidos)
/api/v1/auth/token              POST    200 (sucesso) / 401 (credenciais erradas)
/api/v1/auth/refresh            POST    200 (sucesso) / 401 (token inválido)
/api/v1/auth/me                 GET     200 (sucesso) / 401 (sem token)
"""

import pytest
from httpx import AsyncClient

# ── Dados de teste ─────────────────────────────────────────────────────────
TEST_USER = {
    "email": "aluno@maxclass.com",
    "password": "SenhaSegura@2024",
    "full_name": "Aluno Teste MaxClass",
}


# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
# BLOCO 1 — POST /register
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

@pytest.mark.asyncio
async def test_register_success(async_client: AsyncClient):
    """
    [REGISTER - SUCESSO]
    Deve criar um novo usuário e retornar 201 com os dados do perfil.
    """
    response = await async_client.post("/api/v1/auth/register", json=TEST_USER)

    assert response.status_code == 201, f"Esperado 201, recebido {response.status_code}: {response.text}"

    data = response.json()
    assert data["email"] == TEST_USER["email"]
    assert data["full_name"] == TEST_USER["full_name"]
    assert "id" in data
    # Garante que a senha NUNCA trafega na resposta
    assert "password" not in data
    assert "hashed_password" not in data


@pytest.mark.asyncio
async def test_register_duplicate_email(async_client: AsyncClient):
    """
    [REGISTER - EMAIL DUPLICADO]
    Deve retornar 409 Conflict ao tentar cadastrar o mesmo e-mail duas vezes.
    """
    # Primeiro cadastro
    await async_client.post("/api/v1/auth/register", json=TEST_USER)

    # Segundo cadastro com mesmo email — deve falhar
    response = await async_client.post("/api/v1/auth/register", json=TEST_USER)

    assert response.status_code == 409, f"Esperado 409, recebido {response.status_code}: {response.text}"
    assert "já está cadastrado" in response.json()["detail"].lower()


@pytest.mark.asyncio
async def test_register_invalid_email(async_client: AsyncClient):
    """
    [REGISTER - EMAIL INVÁLIDO]
    Deve retornar 422 Unprocessable Entity para emails com formato inválido.
    """
    payload = {**TEST_USER, "email": "email-invalido-sem-arroba"}
    response = await async_client.post("/api/v1/auth/register", json=payload)

    assert response.status_code == 422


@pytest.mark.asyncio
async def test_register_missing_password(async_client: AsyncClient):
    """
    [REGISTER - SEM SENHA]
    Deve retornar 422 se o campo obrigatório 'password' não for enviado.
    """
    payload = {"email": "aluno2@maxclass.test", "full_name": "Sem Senha"}
    response = await async_client.post("/api/v1/auth/register", json=payload)

    assert response.status_code == 422


# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
# BLOCO 2 — POST /token (Login)
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

@pytest.mark.asyncio
async def test_login_success(async_client: AsyncClient):
    """
    [LOGIN - SUCESSO]
    Deve retornar 200 com access_token e refresh_token após credenciais corretas.
    """
    # Criamos o usuário primeiro
    await async_client.post("/api/v1/auth/register", json=TEST_USER)

    # OAuth2PasswordRequestForm exige form data (não JSON)
    login_data = {
        "username": TEST_USER["email"],
        "password": TEST_USER["password"],
    }
    response = await async_client.post("/api/v1/auth/token", data=login_data)

    assert response.status_code == 200, f"Esperado 200, recebido {response.status_code}: {response.text}"

    data = response.json()
    assert "access_token" in data
    assert "refresh_token" in data
    assert data["token_type"] == "bearer"
    # Token deve ter comprimento real (não empty)
    assert len(data["access_token"]) > 20


@pytest.mark.asyncio
async def test_login_wrong_password(async_client: AsyncClient):
    """
    [LOGIN - SENHA ERRADA]
    Deve retornar 401 Unauthorized com senha incorreta.
    """
    await async_client.post("/api/v1/auth/register", json=TEST_USER)

    login_data = {
        "username": TEST_USER["email"],
        "password": "senha_errada_12345",
    }
    response = await async_client.post("/api/v1/auth/token", data=login_data)

    assert response.status_code == 401


@pytest.mark.asyncio
async def test_login_nonexistent_user(async_client: AsyncClient):
    """
    [LOGIN - USUÁRIO INEXISTENTE]
    Deve retornar 401 para um email que nunca foi cadastrado.
    """
    login_data = {
        "username": "fantasma@maxclass.test",
        "password": "qualquer_senha",
    }
    response = await async_client.post("/api/v1/auth/token", data=login_data)

    assert response.status_code == 401


# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
# BLOCO 3 — GET /me (Perfil Autenticado)
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

@pytest.mark.asyncio
async def test_get_me_success(async_client: AsyncClient):
    """
    [GET /me - SUCESSO]
    Com um JWT válido no cabeçalho, deve retornar 200 com os dados do usuário.
    """
    # Registro + Login para obter token
    await async_client.post("/api/v1/auth/register", json=TEST_USER)
    login_data = {"username": TEST_USER["email"], "password": TEST_USER["password"]}
    login_response = await async_client.post("/api/v1/auth/token", data=login_data)
    access_token = login_response.json()["access_token"]

    # Chamada autenticada
    headers = {"Authorization": f"Bearer {access_token}"}
    response = await async_client.get("/api/v1/auth/me", headers=headers)

    assert response.status_code == 200, f"Esperado 200, recebido {response.status_code}: {response.text}"

    data = response.json()
    assert data["email"] == TEST_USER["email"]
    assert data["full_name"] == TEST_USER["full_name"]


@pytest.mark.asyncio
async def test_get_me_without_token(async_client: AsyncClient):
    """
    [GET /me - SEM TOKEN]
    Deve retornar 401 Unauthorized sem o header Authorization.
    """
    response = await async_client.get("/api/v1/auth/me")

    assert response.status_code == 401


@pytest.mark.asyncio
async def test_get_me_with_invalid_token(async_client: AsyncClient):
    """
    [GET /me - TOKEN INVÁLIDO]
    Deve retornar 401 com um token JWT forjado ou mal formado.
    """
    headers = {"Authorization": "Bearer token.invalido.forjado"}
    response = await async_client.get("/api/v1/auth/me", headers=headers)

    assert response.status_code == 401


# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
# BLOCO 4 — POST /refresh (Renovação de Token)
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

@pytest.mark.asyncio
async def test_refresh_token_success(async_client: AsyncClient):
    """
    [REFRESH - SUCESSO]
    Deve retornar um novo par de tokens usando um refresh_token válido.
    """
    await async_client.post("/api/v1/auth/register", json=TEST_USER)
    login_data = {"username": TEST_USER["email"], "password": TEST_USER["password"]}
    login_response = await async_client.post("/api/v1/auth/token", data=login_data)
    refresh_token = login_response.json()["refresh_token"]

    response = await async_client.post(
        "/api/v1/auth/refresh",
        json={"refresh_token": refresh_token},
    )

    assert response.status_code == 200
    data = response.json()
    assert "access_token" in data
    assert "refresh_token" in data


@pytest.mark.asyncio
async def test_refresh_token_invalid(async_client: AsyncClient):
    """
    [REFRESH - TOKEN INVÁLIDO]
    Deve retornar 401 com um refresh_token forjado.
    """
    response = await async_client.post(
        "/api/v1/auth/refresh",
        json={"refresh_token": "token.invalido.aqui"},
    )

    assert response.status_code == 401


# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
# BLOCO 5 — Endpoints do Sistema
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

@pytest.mark.asyncio
async def test_health_check(async_client: AsyncClient):
    """
    [HEALTH CHECK]
    O endpoint /health deve resretornar 200 sempre.
    Validação básica de que a API está no ar.
    """
    response = await async_client.get("/health")

    assert response.status_code == 200
    data = response.json()
    assert data["status"] == "healthy"
    assert "version" in data
