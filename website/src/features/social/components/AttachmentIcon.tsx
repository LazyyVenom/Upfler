import { FaBullseye, FaCheckSquare, FaLeaf, FaLightbulb } from "react-icons/fa";
import type { PostAttachment } from "../types/feed";

export default function AttachmentIcon({ type }: { type: PostAttachment["attachment_type"] }) {
  if (type === "HABIT_LOG") return <FaLeaf size={12} className="shrink-0 text-ui-accent" />;
  if (type === "LEARNING") return <FaLightbulb size={12} className="shrink-0 text-ui-accent" />;
  if (type === "GOAL") return <FaBullseye size={12} className="shrink-0 text-ui-accent" />;
  return <FaCheckSquare size={12} className="shrink-0 text-ui-accent" />;
}
