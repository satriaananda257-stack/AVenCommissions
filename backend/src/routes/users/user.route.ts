import { Router, RequestHandler } from "express";
import usersController from "../../controllers/users/user.controller";
import { authenticate } from "../../config/middleware/auth.middleware";
import { uploadSingleImage } from "../../config/middleware/upload.middleware";

const router = Router();

router.get("/me", authenticate, usersController.getMyProfile as RequestHandler);
router.patch("/me", authenticate, uploadSingleImage, usersController.updateMyProfile as RequestHandler);
router.get("/me/liked", authenticate, usersController.getMyLiked as RequestHandler);
router.get("/:id", usersController.getUserProfile as RequestHandler);
router.post("/:id/like", authenticate, usersController.likeArtist as RequestHandler);
router.delete("/:id/like", authenticate, usersController.unlikeArtist as RequestHandler);

export default router;
