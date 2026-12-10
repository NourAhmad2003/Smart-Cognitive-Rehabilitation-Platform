from contextlib import asynccontextmanager
from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from app.api.routes.dashboard import router as dashboard_router
from app.api.routes.portal import router as portal_router
from app.api.routes.patient_auth import router as patient_auth_router
from app.core.config import settings
from app.db import Base, engine, SessionLocal, migrate_legacy_schema
from app import models  # noqa: F401
from app.seed import seed_demo_data

@asynccontextmanager
async def lifespan(_: FastAPI):
    Base.metadata.create_all(bind=engine)
    migrate_legacy_schema()
    if settings.seed_demo_data:
        with SessionLocal() as db:
            seed_demo_data(db)
    yield

app = FastAPI(title='Cognitive Rehabilitation Platform API', version='0.2.0', lifespan=lifespan)
app.add_middleware(
    CORSMiddleware,
    allow_origins=[x.strip() for x in settings.cors_origins.split(',') if x.strip()],
    # Flutter's web dev server selects a new localhost port during local development.
    allow_origin_regex=r"https?://(localhost|127\.0\.0\.1)(:\d+)?",
    allow_credentials=True,
    allow_methods=['*'],
    allow_headers=['*'],
)
app.include_router(dashboard_router, prefix='/api')
app.include_router(portal_router, prefix='/api')
app.include_router(patient_auth_router, prefix='/api')

@app.get('/health')
def health():
    return {'status': 'ok'}
