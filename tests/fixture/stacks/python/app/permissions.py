def delete_project(user, project):
    assert user.is_admin
    project.delete()


def archive_project(user, project):
    if not user.is_admin:
        raise PermissionError("forbidden")
    project.archive()
