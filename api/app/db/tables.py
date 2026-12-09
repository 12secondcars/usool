"""Core table definitions mirroring `supabase/migrations/20261201000000_mvp_tables.sql`. Never used to create tables:
the migration is the only schema authority. Queries bind every value; nothing is formatted into SQL."""

from sqlalchemy import (
    ARRAY,
    Boolean,
    Column,
    Date,
    DateTime,
    Double,
    Integer,
    MetaData,
    SmallInteger,
    Table,
    Text,
)
from sqlalchemy.dialects.postgresql import JSONB, UUID

metadata = MetaData()

cache_prayer_times = Table(
    "cache_prayer_times",
    metadata,
    Column("area_key", Text, primary_key=True),
    Column("date", Date, primary_key=True),
    Column("method", SmallInteger, primary_key=True),
    Column("school", SmallInteger, primary_key=True),
    Column("payload", JSONB, nullable=False),
    Column("fetched_at", DateTime(timezone=True), nullable=False),
)

cache_api = Table(
    "cache_api",
    metadata,
    Column("endpoint", Text, primary_key=True),
    Column("params_hash", Text, primary_key=True),
    Column("payload", JSONB, nullable=False),
    Column("fetched_at", DateTime(timezone=True), nullable=False),
    Column("ttl_s", Integer, nullable=False),
)

partner_orgs = Table(
    "partner_orgs",
    metadata,
    Column("id", UUID(as_uuid=False), primary_key=True),
    Column("slug", Text, nullable=False),
    Column("name", Text, nullable=False),
    Column("type", Text, nullable=False),
    Column("city", Text, nullable=False),
    Column("lat", Double, nullable=False),
    Column("lon", Double, nullable=False),
    Column("jumuah", JSONB),
    Column("new_muslim_circle", JSONB),
    Column("contact_url", Text),
    Column("schools", ARRAY(Text), nullable=False),
    Column("verified_at", Date, nullable=False),
    Column("active", Boolean, nullable=False),
)

content_reports = Table(
    "content_reports",
    metadata,
    Column("lesson_id", Text, nullable=False),
    Column("block_id", Text, nullable=False),
    Column("content_version", Text, nullable=False),
    Column("message", Text, nullable=False),
    Column("app_version", Text, nullable=False),
    Column("created_at", DateTime(timezone=True), nullable=False),
)

app_config = Table(
    "app_config",
    metadata,
    Column("key", Text, primary_key=True),
    Column("value", JSONB, nullable=False),
)
