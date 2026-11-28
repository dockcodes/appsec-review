from pydantic import BaseModel, ConfigDict


class ProfileIn(BaseModel):
    model_config = ConfigDict(extra="allow")
    name: str


class ProfileStrict(BaseModel):
    model_config = ConfigDict(extra="forbid")
    name: str
